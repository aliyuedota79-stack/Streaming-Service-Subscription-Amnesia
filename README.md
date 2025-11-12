# Streaming Service Subscription Amnesia

## Overview

A blockchain-based smart contract system designed to track and catalog monthly subscription charges for streaming platforms that users often forget they're paying for. This project uses Clarity smart contracts on the Stacks blockchain to provide transparent and immutable records of subscription patterns.

## Description

Catalogs monthly charges for platforms you forgot you're paying for. This system helps users maintain awareness of their recurring subscriptions by tracking key behavioral patterns in subscription management.

## Core Concepts

### Free Trial to Autopay Transition
Tracks the silent conversion from "just browsing" to active billing. This contract monitors when free trials automatically convert to paid subscriptions, helping users understand their subscription commitment patterns.

### Cancel Intention Execution Gap
Measures the lag between "I should cancel" and actually canceling. This contract provides insights into the behavioral gap between subscription cancellation intentions and actual execution.

## Architecture

The system consists of two primary smart contracts:

1. **free-trial-to-autopay-transition.clar** - Handles tracking of trial-to-paid conversions
2. **cancel-intention-execution-gap.clar** - Monitors cancellation intention vs execution timing

## Features

- **Subscription Tracking**: Record and monitor streaming service subscriptions
- **Trial Period Management**: Track free trial start dates and conversion points
- **Cancellation Intent Logging**: Document when users intend to cancel services
- **Gap Analysis**: Calculate time differences between intention and action
- **Transparent Records**: Immutable blockchain-based subscription history
- **User Analytics**: Provide insights into subscription behavior patterns

## Technology Stack

- **Blockchain**: Stacks Blockchain
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Testing Framework**: Clarinet Testing Suite

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Node.js and npm (for additional tooling)

### Installation

```bash
git clone https://github.com/aliyuedota79-stack/Streaming-Service-Subscription-Amnesia.git
cd Streaming-Service-Subscription-Amnesia
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Open Clarinet console
clarinet console
```

## Project Structure

```
Streaming-Service-Subscription-Amnesia/
├── contracts/
│   ├── free-trial-to-autopay-transition.clar
│   └── cancel-intention-execution-gap.clar
├── tests/
│   ├── free-trial-to-autopay-transition_test.ts
│   └── cancel-intention-execution-gap_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Smart Contract Details

### Free Trial to Autopay Transition Contract

Monitors and records:
- Service name and provider
- Trial start dates
- Trial end dates
- Conversion to paid status
- Monthly subscription fees
- User notification preferences

### Cancel Intention Execution Gap Contract

Tracks:
- Service subscription details
- Cancellation intention timestamps
- Actual cancellation timestamps
- Calculated time gaps
- Behavioral pattern analysis
- Reminder configurations

## Use Cases

1. **Personal Finance Management**: Track all streaming subscriptions in one place
2. **Budget Planning**: Understand recurring monthly charges
3. **Behavioral Insights**: Analyze subscription commitment patterns
4. **Procrastination Metrics**: Measure delay between intention and action
5. **Financial Awareness**: Reduce forgotten subscription costs

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - See LICENSE file for details

## Contact

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built with Clarinet and deployed on the Stacks blockchain, leveraging the security and transparency of blockchain technology for personal financial tracking.
