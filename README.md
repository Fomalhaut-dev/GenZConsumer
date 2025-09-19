# GenZConsumer

**Synthetic Assets Smart Contract for Generation Z Consumer Behavior Exposure**

GenZConsumer is a Clarity smart contract deployed on the Stacks blockchain that enables users to mint and trade synthetic assets tracking Generation Z consumer behavior indices. The contract provides exposure to various consumer categories including social media, food delivery, gaming, and other Gen Z spending patterns.

## 🌟 Features

- **Synthetic Asset Creation**: Create synthetic tokens representing Gen Z consumer behavior in different categories
- **Collateralized Minting**: Mint synthetic tokens by providing STX as collateral with a minimum 150% collateral ratio
- **Oracle Integration**: Real-time price feeds and consumer behavior index updates
- **Position Management**: Track user positions with collateral ratios and health factors
- **Token Transfers**: Transfer synthetic tokens between users
- **Risk Management**: Built-in liquidation mechanisms and health factor monitoring
- **Emergency Controls**: Contract pause functionality for emergency situations

## 🔧 Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2.5
- **Precision**: 6 decimal places (1,000,000 precision factor)
- **Minimum Collateral Ratio**: 150%
- **Collateral Asset**: STX tokens

### Smart Contract Architecture

```
GenZConsumer.clar
├── Fungible Token: genzconsumer-token
├── Data Maps:
│   ├── synthetic-assets (asset definitions)
│   ├── user-positions (collateral & synthetic amounts)
│   ├── consumer-indices (behavior data)
│   └── token-balances (user balances)
└── Core Functions:
    ├── Asset Management
    ├── Minting/Burning
    ├── Oracle Updates
    └── Position Monitoring
```

## 🚀 Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Stacks CLI](https://docs.stacks.co/docs/clarity/cli) (optional)
- Node.js 16+ for development

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GenZConsumer
```

2. Navigate to the contract directory:
```bash
cd GenZConsumer_contract
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## 📖 Usage Examples

### Creating a Synthetic Asset (Oracle Admin Only)

```clarity
;; Create a synthetic asset for social media spending
(contract-call? .GenZConsumer create-synthetic-asset
  "Gen Z Social Media Index"
  "GZSMI"
  "social-media"
  u1000000) ;; Initial price: 1.0 STX
```

### Minting Synthetic Tokens

```clarity
;; Mint 100 synthetic tokens with 150 STX collateral
(contract-call? .GenZConsumer mint-synthetic
  u1           ;; asset-id
  u150000000   ;; collateral amount (150 STX)
  u100000000)  ;; synthetic amount (100 tokens)
```

### Burning Synthetic Tokens

```clarity
;; Burn 50 synthetic tokens to retrieve collateral
(contract-call? .GenZConsumer burn-synthetic
  u1          ;; asset-id
  u50000000)  ;; synthetic amount to burn
```

### Checking Position Health

```clarity
;; Check if position is healthy (>1.0 is safe)
(contract-call? .GenZConsumer get-position-health
  'SP1234...ABCD  ;; user principal
  u1)             ;; asset-id
```

## 📚 Contract Functions Documentation

### Public Functions

#### Asset Management

- **`create-synthetic-asset`**: Create new synthetic asset for a Gen Z consumer category
  - Parameters: `name`, `symbol`, `category`, `initial-price`
  - Authorization: Oracle admin only
  - Returns: Asset ID

- **`update-oracle-price`**: Update price feed for synthetic asset
  - Parameters: `asset-id`, `new-price`
  - Authorization: Oracle admin only

- **`update-consumer-index`**: Update consumer behavior index data
  - Parameters: `category`, `index-value`, `volume-24h`, `sentiment-score`, `data-sources`
  - Authorization: Oracle admin only

#### Position Management

- **`mint-synthetic`**: Mint synthetic tokens with STX collateral
  - Parameters: `asset-id`, `collateral-amount`, `synthetic-amount`
  - Minimum collateral ratio: 150%

- **`burn-synthetic`**: Burn synthetic tokens and withdraw collateral
  - Parameters: `asset-id`, `synthetic-amount`
  - Returns: Collateral amount returned

- **`transfer-synthetic`**: Transfer synthetic tokens between users
  - Parameters: `asset-id`, `amount`, `recipient`

#### Administrative

- **`set-contract-paused`**: Emergency pause/unpause contract
  - Parameters: `paused` (boolean)
  - Authorization: Contract owner only

### Read-Only Functions

- **`get-asset-info`**: Get synthetic asset information
- **`get-user-position`**: Get user position details
- **`get-consumer-index`**: Get consumer behavior index data
- **`get-token-balance`**: Get user's synthetic token balance
- **`get-total-assets`**: Get total number of assets created
- **`is-contract-paused`**: Check if contract is paused
- **`get-liquidation-price`**: Calculate liquidation price for position
- **`get-position-health`**: Get position health factor

## 🚀 Deployment Guide

### Testnet Deployment

1. Configure Clarinet for testnet:
```bash
clarinet deployments apply --devnet
```

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review contract thoroughly
2. Update Mainnet.toml settings
3. Deploy with:
```bash
clarinet deployments apply --mainnet
```

### Environment Configuration

The contract supports different network configurations:

- **Devnet**: Local development environment
- **Testnet**: Stacks testnet for testing
- **Mainnet**: Production Stacks network

Configuration files are located in the `settings/` directory.

## 🔒 Security Considerations

### Risk Factors

1. **Oracle Risk**: Price feeds depend on trusted oracle updates
2. **Collateral Risk**: STX price volatility affects collateral value
3. **Liquidation Risk**: Positions below 150% collateral ratio may be liquidated
4. **Smart Contract Risk**: Code vulnerabilities or bugs

### Security Features

- **Minimum Collateral Ratio**: 150% overcollateralization requirement
- **Authorization Checks**: Admin-only functions protected
- **Emergency Pause**: Contract can be paused in emergencies
- **Input Validation**: All inputs validated for correctness
- **Reentrancy Protection**: Safe state updates and transfers

### Best Practices

1. **Monitor Positions**: Regularly check position health factors
2. **Maintain Collateral**: Keep collateral ratio well above 150%
3. **Oracle Reliability**: Ensure oracle data is fresh and accurate
4. **Gradual Scaling**: Start with small positions to test functionality

### Audit Recommendations

- Conduct thorough code review before mainnet deployment
- Test all functions extensively on testnet
- Implement monitoring systems for oracle data freshness
- Consider multi-signature controls for administrative functions

## 🤝 Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## 📄 License

This project is licensed under the [MIT License](LICENSE).

## 📞 Support

For questions, issues, or support:

- Create an issue in the GitHub repository
- Review the Clarity documentation
- Join the Stacks community forums

---

**Disclaimer**: This smart contract involves financial risk. Users should understand the risks involved and only interact with amounts they can afford to lose. This is experimental software and should be used at your own risk.