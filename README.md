
A decentralized autonomous organization (DAO) smart contract built on Stacks blockchain that enables neighborhood residents to collectively manage security funding and make spending decisions through democratic voting.

## Overview

The Neighborhood Security DAO allows residents to:
- Pool funds together for neighborhood security initiatives
- Propose spending decisions for security services
- Vote democratically on security spending proposals
- Track member contributions and voting power
- Manage security fund disbursements transparently

## Core Features

### Membership Management
- Residents can join the DAO by contributing STX tokens
- Members receive voting power proportional to their contributions
- Member status and contribution history are tracked on-chain

### Proposal System
- Any member can create spending proposals for security services
- Proposals include recipient address, amount, and description
- Proposals have configurable voting periods
- Each proposal tracks votes for and against

### Voting Mechanism
- Members vote with power proportional to their contributions
- One vote per member per proposal
- Proposals pass if votes-for exceed votes-against at deadline
- Voting period prevents premature execution

### Fund Management
- Secure treasury holds all pooled funds
- Funds only released when proposals pass
- Complete transparency of all transactions
- Member withdrawal capability (with restrictions)

## Contract Functions

### Public Functions
- `join-dao` - Join the DAO with STX contribution
- `create-proposal` - Submit a new spending proposal
- `vote-on-proposal` - Cast vote on active proposal
- `execute-proposal` - Execute a passed proposal
- `contribute-more` - Add additional funds to membership
- `update-voting-period` - Admin function to adjust voting duration

### Read-Only Functions
- `get-member-info` - Retrieve member details
- `get-proposal-info` - Get proposal details
- `get-dao-stats` - View DAO statistics
- `get-voting-power` - Check member's voting power
- `is-proposal-passed` - Check if proposal has passed

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
cd neighborhood-security-dao
clarinet check
```

### Testing

```bash
clarinet test
```

## Project Structure

```
neighborhood-security-dao/
├── contracts/
│   └── neighborhood-security-dao.clar
├── tests/
│   └── neighborhood-security-dao_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Considerations

- All funds are held securely in the contract
- Proposals require majority approval
- No single point of failure for fund management
- Transparent voting and fund tracking
- Members retain withdrawal rights (subject to DAO rules)

## License

MIT License
