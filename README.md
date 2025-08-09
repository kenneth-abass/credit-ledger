# CreditLedger Protocol

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Clarity Version](https://img.shields.io/badge/Clarity-3.0-blue)](https://clarity-lang.org/)
[![Stacks](https://img.shields.io/badge/Built%20on-Stacks-purple)](https://stacks.co/)

> Revolutionary Bitcoin-native credit infrastructure that transforms digital lending through tamper-proof, on-chain credit histories.

## Overview

CreditLedger represents the next evolution in decentralized finance, pioneering a trustless credit ecosystem where borrowers earn reputation through verifiable on-chain behavior. Unlike traditional credit systems that rely on centralized authorities, this protocol harnesses Bitcoin's security through Stacks to create immutable credit profiles.

### Key Features

- **🔐 Trustless Credit Scoring**: Dynamic credit profiles built through on-chain transaction history
- **📈 Progressive Incentives**: Better lending terms unlocked through demonstrated financial responsibility  
- **⚡ Dynamic Risk Assessment**: Real-time collateral and interest rate adjustments based on proven track records
- **🏦 Capital Efficient**: Smart collateral requirements that decrease with improved creditworthiness
- **🔒 Bitcoin Security**: Leverages Bitcoin's proven security model through Stacks Layer-2

## Architecture

The protocol consists of three core components:

### 1. Credit Scoring Engine

- **Score Range**: 50-100 points
- **Starting Score**: 50 (minimum floor for all new users)
- **Loan Eligibility**: Minimum 70 points required
- **Score Evolution**: +2 points per successful repayment, -10 points per default

### 2. Dynamic Collateral System

- **Adaptive Requirements**: Collateral ratios decrease as credit scores improve
- **Formula**: `collateral_ratio = 100 - (score * 50 / 100)`
- **Range**: 50%-75% collateral requirements based on creditworthiness

### 3. Risk-Based Interest Rates

- **Base Rate**: 10%
- **Credit Discount**: Up to 5% reduction for highest credit scores
- **Formula**: `rate = 10 - (score * 5 / 100)`

## Smart Contract API

### Core Functions

#### Initialize Credit Profile

```clarity
(initialize-score)
```

Creates a new credit profile for first-time protocol participants.

#### Request Loan

```clarity
(request-loan (amount uint) (collateral uint) (duration uint))
```

Submit loan applications with customizable terms and automatic creditworthiness validation.

**Parameters:**

- `amount`: Loan amount in microSTX
- `collateral`: Collateral amount in microSTX  
- `duration`: Loan duration in blocks (max ~1 year)

#### Repay Loan

```clarity
(repay-loan (loan-id uint) (amount uint))
```

Process loan repayments with automatic credit score updates.

### Read-Only Functions

#### Get User Credit Score

```clarity
(get-user-score (user principal))
```

Returns comprehensive credit profile including score, borrowing history, and statistics.

#### Get Loan Details

```clarity
(get-loan (loan-id uint))
```

Retrieve detailed loan information including terms, status, and repayment progress.

#### Get Active Loans

```clarity
(get-user-active-loans (user principal))
```

Query a user's current active loan portfolio (max 5 concurrent loans).

### Administrative Functions

#### Mark Loan as Defaulted

```clarity
(mark-loan-defaulted (loan-id uint))
```

Process loan defaults for overdue obligations (contract owner only).

## Usage Examples

### 1. Getting Started

```bash
# Initialize your credit profile
clarinet console
> (contract-call? .credit-ledger initialize-score)

# Check your initial credit score
> (contract-call? .credit-ledger get-user-score tx-sender)
```

### 2. Requesting a Loan

```clarity
;; Request 1000 STX loan with 600 STX collateral for 1000 blocks
(contract-call? .credit-ledger request-loan u1000000000 u600000000 u1000)
```

### 3. Making Repayments

```clarity
;; Repay 500 STX towards loan #1
(contract-call? .credit-ledger repay-loan u1 u500000000)
```

## Development Setup

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) >= 2.0
- [Node.js](https://nodejs.org/) >= 18
- [Stacks CLI](https://docs.stacks.co/stacks-cli)

### Installation

```bash
# Clone the repository
git clone https://github.com/kenneth-abass/credit-ledger.git
cd credit-ledger

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run test suite
npm test
```

### Testing

The project includes comprehensive unit tests covering all protocol functions:

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Run tests in watch mode
npm run test:watch
```

### Deployment

#### Testnet Deployment

```bash
# Deploy to Stacks testnet
clarinet deploy --testnet
```

#### Mainnet Deployment

```bash
# Deploy to Stacks mainnet
clarinet deploy --mainnet
```

## Protocol Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| MIN_SCORE | 50 | Starting credit floor |
| MAX_SCORE | 100 | Maximum achievable score |
| MIN_LOAN_SCORE | 70 | Minimum score for loan eligibility |
| MAX_ACTIVE_LOANS | 5 | Maximum concurrent loans per user |
| MAX_LOAN_DURATION | 52,560 blocks | ~1 year maximum loan term |
| SCORE_INCREASE | +2 | Points gained per successful repayment |
| SCORE_DECREASE | -10 | Points lost per loan default |

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u1 | ERR-UNAUTHORIZED | Unauthorized access attempt |
| u2 | ERR-INSUFFICIENT-BALANCE | Insufficient balance for operation |
| u3 | ERR-INVALID-AMOUNT | Invalid loan/repayment amount |
| u4 | ERR-LOAN-NOT-FOUND | Loan ID not found |
| u5 | ERR-LOAN-DEFAULTED | Loan already marked as defaulted |
| u6 | ERR-INSUFFICIENT-SCORE | Credit score below minimum threshold |
| u7 | ERR-ACTIVE-LOAN | Too many active loans |
| u8 | ERR-NOT-DUE | Loan not yet due for default |
| u9 | ERR-INVALID-DURATION | Invalid loan duration |
| u10 | ERR-INVALID-LOAN-ID | Invalid loan identifier |

## Security Considerations

### Audit Status

⚠️ **This protocol is in development and has not been audited.** Use at your own risk.

### Risk Factors

- **Smart Contract Risk**: Potential bugs in contract logic
- **Economic Risk**: Market volatility affecting collateral values
- **Centralization Risk**: Contract owner has administrative privileges

### Best Practices

- Test thoroughly on testnet before mainnet deployment
- Start with small loan amounts to build credit history
- Monitor collateral ratios during market volatility
- Keep private keys secure and use hardware wallets

## Roadmap

### Phase 1: Core Protocol ✅

- [x] Basic credit scoring system
- [x] Loan request and repayment functionality
- [x] Dynamic collateral calculations
- [x] Comprehensive test suite

### Phase 2: Enhanced Features 🚧

- [ ] Multi-collateral asset support
- [ ] Liquidation mechanisms
- [ ] Credit delegation
- [ ] Integration with DeFi protocols

### Phase 3: Governance & Scaling 📋

- [ ] DAO governance implementation
- [ ] Cross-chain compatibility
- [ ] Advanced credit scoring algorithms
- [ ] Institutional lending features

## Contributing

We welcome contributions from the community! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

### Development Workflow

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Write tests for your changes
4. Ensure all tests pass (`npm test`)
5. Check contract syntax (`clarinet check`)
6. Commit your changes (`git commit -m 'Add amazing feature'`)
7. Push to the branch (`git push origin feature/amazing-feature`)
8. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
