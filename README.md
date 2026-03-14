## Overview

The Infrastructure DAO enables transparent tracking of city infrastructure maintenance needs, funding allocation, and work completion. Citizens can propose maintenance projects, vote on priorities, and monitor progress through a decentralized governance system.

## Features

### Core Functionality
- **Project Proposals**: Citizens can submit infrastructure maintenance proposals
- **Voting System**: Token-based voting for project prioritization
- **Funding Management**: Transparent fund allocation and tracking
- **Work Progress**: Track maintenance work from proposal to completion
- **Reputation System**: Build contractor and citizen reputation through participation

### Smart Contract Features
- Proposal creation and management
- Voting mechanisms with configurable thresholds
- Fund escrow and release
- Project status tracking
- Member management and permissions
- Emergency proposal system for critical infrastructure

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Node.js for running tests

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd infra-dao
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Contract Architecture

### Main Contract: `infra-dao.clar`

The main contract handles all DAO operations including:

- **Data Structures**:
  - Projects: Track infrastructure maintenance proposals
  - Votes: Record voting decisions
  - Members: Manage DAO participants
  - Funding: Track financial allocations

- **Core Functions**:
  - `create-proposal`: Submit new maintenance proposals
  - `vote-on-proposal`: Cast votes on active proposals
  - `execute-proposal`: Execute approved proposals
  - `fund-project`: Allocate funds to approved projects
  - `complete-project`: Mark projects as completed

## Usage Examples

### Creating a Proposal
```clarity
(contract-call? .infra-dao create-proposal
  "Repair Main Street Pothole"
  "Critical pothole repair needed at intersection"
  u50000  ;; 500 STX requested
  u1000   ;; 10 blocks voting period
)
```

### Voting on a Proposal
```clarity
(contract-call? .infra-dao vote-on-proposal u1 true)
```

### Funding a Project
```clarity
(contract-call? .infra-dao fund-project u1)
```

## Governance Model

- **Voting Weight**: Based on DAO token holdings
- **Quorum Requirements**: Minimum 20% participation for proposal approval
- **Voting Period**: Configurable timeframe for proposal voting
- **Execution Threshold**: 60% approval required for standard proposals
- **Emergency Proposals**: Fast-track system for critical infrastructure

## Testing

Run the test suite:
```bash
clarinet test
```

Run contract checks:
```bash
clarinet check
```

## Deployment

1. Configure network settings in `settings/` directory
2. Deploy using Clarinet:
```bash
clarinet deploy --network testnet
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and ensure they pass
5. Submit a pull request

## License

This project is open source and available under the MIT License.

## Support

For questions or support, please open an issue in the repository or contact the development team.

---

**Built with Clarity on Stacks** 🏗️