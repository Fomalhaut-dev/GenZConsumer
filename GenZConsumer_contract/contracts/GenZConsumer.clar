
;; title: GenZConsumer
;; version: 1.0.0
;; summary: Synthetic assets smart contract providing Generation Z consumer behavior and spending pattern exposure
;; description: This contract allows users to mint and trade synthetic assets that track Generation Z consumer behavior indices

;; traits
;;

;; token definitions
(define-fungible-token genzconsumer-token)

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INSUFFICIENT_BALANCE (err u101))
(define-constant ERR_INVALID_AMOUNT (err u102))
(define-constant ERR_ASSET_NOT_FOUND (err u103))
(define-constant ERR_ORACLE_EXPIRED (err u104))
(define-constant ERR_MIN_COLLATERAL_RATIO (err u105))

;; Minimum collateral ratio (150%)
(define-constant MIN_COLLATERAL_RATIO u150)
(define-constant PRECISION u1000000) ;; 6 decimal precision

;; data vars
(define-data-var contract-paused bool false)
(define-data-var total-assets-created uint u0)
(define-data-var oracle-admin principal CONTRACT_OWNER)

;; data maps
;; Synthetic asset definitions
(define-map synthetic-assets
  { asset-id: uint }
  {
    name: (string-ascii 50),
    symbol: (string-ascii 10),
    total-supply: uint,
    oracle-price: uint,
    last-updated: uint,
    is-active: bool,
    category: (string-ascii 30) ;; e.g., "social-media", "food-delivery", "gaming"
  }
)

;; User positions in synthetic assets
(define-map user-positions
  { user: principal, asset-id: uint }
  {
    collateral-amount: uint, ;; STX collateral
    synthetic-amount: uint,  ;; Synthetic tokens minted
    collateral-ratio: uint,
    last-interaction: uint
  }
)

;; Oracle data for Gen Z consumer behavior indices
(define-map consumer-indices
  { category: (string-ascii 30) }
  {
    index-value: uint,
    volume-24h: uint,
    sentiment-score: uint,
    last-updated: uint,
    data-sources: uint ;; Number of data sources
  }
)

;; User balances for synthetic tokens
(define-map token-balances
  { user: principal, asset-id: uint }
  { balance: uint }
)

;; public functions

;; Initialize a new synthetic asset for a Gen Z consumer category
(define-public (create-synthetic-asset
    (name (string-ascii 50))
    (symbol (string-ascii 10))
    (category (string-ascii 30))
    (initial-price uint))
  (let
    ((asset-id (+ (var-get total-assets-created) u1)))
    (asserts! (is-eq tx-sender (var-get oracle-admin)) ERR_NOT_AUTHORIZED)
    (asserts! (> initial-price u0) ERR_INVALID_AMOUNT)

    (map-set synthetic-assets
      { asset-id: asset-id }
      {
        name: name,
        symbol: symbol,
        total-supply: u0,
        oracle-price: initial-price,
        last-updated: block-height,
        is-active: true,
        category: category
      }
    )

    (var-set total-assets-created asset-id)
    (ok asset-id)
  )
)

;; Mint synthetic tokens by providing STX collateral
(define-public (mint-synthetic
    (asset-id uint)
    (collateral-amount uint)
    (synthetic-amount uint))
  (let
    ((asset-info (unwrap! (map-get? synthetic-assets { asset-id: asset-id }) ERR_ASSET_NOT_FOUND))
     (oracle-price (get oracle-price asset-info))
     (required-collateral (* (* synthetic-amount oracle-price) MIN_COLLATERAL_RATIO))
     (actual-collateral (* collateral-amount PRECISION))
     (current-position (default-to
       { collateral-amount: u0, synthetic-amount: u0, collateral-ratio: u0, last-interaction: u0 }
       (map-get? user-positions { user: tx-sender, asset-id: asset-id })))
     (new-collateral (+ (get collateral-amount current-position) collateral-amount))
     (new-synthetic (+ (get synthetic-amount current-position) synthetic-amount))
     (new-ratio (/ (* new-collateral PRECISION) (* new-synthetic oracle-price))))

    (asserts! (get is-active asset-info) ERR_ASSET_NOT_FOUND)
    (asserts! (> synthetic-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= actual-collateral required-collateral) ERR_MIN_COLLATERAL_RATIO)
    (asserts! (not (var-get contract-paused)) ERR_NOT_AUTHORIZED)

    ;; Transfer STX collateral from user
    (try! (stx-transfer? collateral-amount tx-sender (as-contract tx-sender)))

    ;; Update user position
    (map-set user-positions
      { user: tx-sender, asset-id: asset-id }
      {
        collateral-amount: new-collateral,
        synthetic-amount: new-synthetic,
        collateral-ratio: new-ratio,
        last-interaction: block-height
      }
    )

    ;; Mint synthetic tokens to user and update total supply
    (begin
      (mint-tokens asset-id tx-sender synthetic-amount)
      (map-set synthetic-assets
        { asset-id: asset-id }
        (merge asset-info { total-supply: (+ (get total-supply asset-info) synthetic-amount) })
      )
      (ok true)
    )
  )
)

;; Burn synthetic tokens and withdraw collateral
(define-public (burn-synthetic
    (asset-id uint)
    (synthetic-amount uint))
  (let
    ((asset-info (unwrap! (map-get? synthetic-assets { asset-id: asset-id }) ERR_ASSET_NOT_FOUND))
     (user-position (unwrap! (map-get? user-positions { user: tx-sender, asset-id: asset-id }) ERR_INSUFFICIENT_BALANCE))
     (user-synthetic (get synthetic-amount user-position))
     (user-collateral (get collateral-amount user-position))
     (oracle-price (get oracle-price asset-info))
     (collateral-to-return (/ (* synthetic-amount user-collateral) user-synthetic))
     (remaining-synthetic (- user-synthetic synthetic-amount))
     (remaining-collateral (- user-collateral collateral-to-return)))

    (asserts! (>= user-synthetic synthetic-amount) ERR_INSUFFICIENT_BALANCE)
    (asserts! (> synthetic-amount u0) ERR_INVALID_AMOUNT)

    ;; Burn synthetic tokens from user
    (try! (burn-tokens asset-id tx-sender synthetic-amount))

    ;; Return collateral to user
    (try! (as-contract (stx-transfer? collateral-to-return tx-sender tx-sender)))

    ;; Update user position
    (if (is-eq remaining-synthetic u0)
      ;; Remove position entirely if no synthetic tokens left
      (map-delete user-positions { user: tx-sender, asset-id: asset-id })
      ;; Update position with remaining amounts
      (map-set user-positions
        { user: tx-sender, asset-id: asset-id }
        {
          collateral-amount: remaining-collateral,
          synthetic-amount: remaining-synthetic,
          collateral-ratio: (if (> remaining-synthetic u0)
            (/ (* remaining-collateral PRECISION) (* remaining-synthetic oracle-price))
            u0),
          last-interaction: block-height
        }
      )
    )

    ;; Update total supply
    (map-set synthetic-assets
      { asset-id: asset-id }
      (merge asset-info { total-supply: (- (get total-supply asset-info) synthetic-amount) })
    )

    (ok collateral-to-return)
  )
)

;; Update oracle price for synthetic asset (oracle admin only)
(define-public (update-oracle-price
    (asset-id uint)
    (new-price uint))
  (let
    ((asset-info (unwrap! (map-get? synthetic-assets { asset-id: asset-id }) ERR_ASSET_NOT_FOUND)))

    (asserts! (is-eq tx-sender (var-get oracle-admin)) ERR_NOT_AUTHORIZED)
    (asserts! (> new-price u0) ERR_INVALID_AMOUNT)

    (map-set synthetic-assets
      { asset-id: asset-id }
      (merge asset-info
        {
          oracle-price: new-price,
          last-updated: block-height
        }
      )
    )

    (ok true)
  )
)

;; Update consumer behavior index data
(define-public (update-consumer-index
    (category (string-ascii 30))
    (index-value uint)
    (volume-24h uint)
    (sentiment-score uint)
    (data-sources uint))
  (begin
    (asserts! (is-eq tx-sender (var-get oracle-admin)) ERR_NOT_AUTHORIZED)

    (map-set consumer-indices
      { category: category }
      {
        index-value: index-value,
        volume-24h: volume-24h,
        sentiment-score: sentiment-score,
        last-updated: block-height,
        data-sources: data-sources
      }
    )

    (ok true)
  )
)

;; Transfer synthetic tokens between users
(define-public (transfer-synthetic
    (asset-id uint)
    (amount uint)
    (recipient principal))
  (let
    ((sender-balance (get-token-balance tx-sender asset-id))
     (recipient-balance (get-token-balance recipient asset-id)))

    (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)

    ;; Update balances
    (map-set token-balances
      { user: tx-sender, asset-id: asset-id }
      { balance: (- sender-balance amount) }
    )

    (map-set token-balances
      { user: recipient, asset-id: asset-id }
      { balance: (+ recipient-balance amount) }
    )

    (ok true)
  )
)

;; Emergency pause/unpause contract (owner only)
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set contract-paused paused)
    (ok true)
  )
)

;; read only functions

;; Get synthetic asset information
(define-read-only (get-asset-info (asset-id uint))
  (map-get? synthetic-assets { asset-id: asset-id })
)

;; Get user position for a specific asset
(define-read-only (get-user-position (user principal) (asset-id uint))
  (map-get? user-positions { user: user, asset-id: asset-id })
)

;; Get consumer behavior index data
(define-read-only (get-consumer-index (category (string-ascii 30)))
  (map-get? consumer-indices { category: category })
)

;; Get user's synthetic token balance
(define-read-only (get-token-balance (user principal) (asset-id uint))
  (default-to u0
    (get balance (map-get? token-balances { user: user, asset-id: asset-id }))
  )
)

;; Get total number of assets created
(define-read-only (get-total-assets)
  (var-get total-assets-created)
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

;; Calculate liquidation price for a position
(define-read-only (get-liquidation-price (user principal) (asset-id uint))
  (let
    ((position (map-get? user-positions { user: user, asset-id: asset-id })))
    (match position
      pos (ok (/ (* (get collateral-amount pos) PRECISION)
               (* (get synthetic-amount pos) MIN_COLLATERAL_RATIO)))
      (err ERR_ASSET_NOT_FOUND)
    )
  )
)

;; Get health factor of a position (>1 is healthy, <1 is liquidatable)
(define-read-only (get-position-health (user principal) (asset-id uint))
  (let
    ((position (map-get? user-positions { user: user, asset-id: asset-id }))
     (asset-info (map-get? synthetic-assets { asset-id: asset-id })))
    (match position
      pos (match asset-info
            asset (ok (/ (* (get collateral-amount pos) PRECISION)
                       (* (* (get synthetic-amount pos) (get oracle-price asset)) MIN_COLLATERAL_RATIO)))
            (err ERR_ASSET_NOT_FOUND))
      (err ERR_ASSET_NOT_FOUND)
    )
  )
)

;; private functions

;; Internal function to mint synthetic tokens
(define-private (mint-tokens (asset-id uint) (recipient principal) (amount uint))
  (let
    ((current-balance (get-token-balance recipient asset-id)))
    (map-set token-balances
      { user: recipient, asset-id: asset-id }
      { balance: (+ current-balance amount) }
    )
  )
)

;; Internal function to burn synthetic tokens
(define-private (burn-tokens (asset-id uint) (from principal) (amount uint))
  (let
    ((current-balance (get-token-balance from asset-id)))
    (asserts! (>= current-balance amount) ERR_INSUFFICIENT_BALANCE)
    (map-set token-balances
      { user: from, asset-id: asset-id }
      { balance: (- current-balance amount) }
    )
    (ok true)
  )
)
