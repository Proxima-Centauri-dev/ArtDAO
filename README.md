# ArtDAO

Community-driven visual arts governance platform for design selection and creative project awards featuring portfolio-based evaluation and reputation weighting.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

ArtDAO is a decentralized autonomous organization (DAO) built on the Stacks blockchain using Clarity smart contracts. It enables communities to collectively manage creative projects, evaluate artwork submissions through portfolio-based assessment, and distribute awards to winning artists through reputation-weighted voting.

The platform incentivizes quality participation by awarding reputation points for submissions, votes, and wins, creating a meritocratic system where experienced and proven artists have greater influence in governance decisions.

## Features

### Membership System
- Portfolio-based member registration with URI storage
- Reputation tracking and management
- Member activity statistics (submissions, wins, votes cast)
- Self-service membership deactivation
- Starting reputation of 10 points for new members

### Project Management
- Create creative projects/awards with customizable deadlines
- Configurable submission and voting periods (block-based)
- Project funding through STX treasury contributions
- Project lifecycle management (submission, voting, completed, cancelled)
- Minimum reputation requirement (50) to propose new projects

### Artwork Submissions
- Submit artwork with URI and description to active projects
- One submission per artist per project
- Automatic reputation gain (+5) for each submission
- Deadline enforcement based on block height

### Reputation-Weighted Voting
- Vote weight calculated as: `1 + (reputation / 100)`
- Minimum reputation (10) required to vote
- One vote per member per project
- Automatic reputation gain (+1) for voting participation
- Both raw vote count and weighted vote tracking

### Award Distribution
- Automatic STX transfer to winning artists
- Winner reputation bonus (+25 points)
- Treasury management for project funding
- Transparent finalization process

### Administrative Controls
- Contract owner privileges for emergency actions
- Project cancellation (owner or creator)
- Reputation grants for exceptional contributions
- DAO active/inactive toggle

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Smart Contract Language | Clarity |
| Contract Version | 1.0.0 |
| Minimum Reputation to Vote | 10 |
| Minimum Reputation to Propose | 50 |
| Reputation Decay Period | 52,560 blocks (~1 year) |
| Base Vote Weight | 1 |
| Reputation per Win | 25 |
| Reputation per Submission | 5 |
| Reputation per Vote | 1 |
| Starting Reputation | 10 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-ALREADY-MEMBER | Address is already registered as member |
| u102 | ERR-NOT-MEMBER | Address is not a registered member |
| u103 | ERR-INVALID-PORTFOLIO | Portfolio URI is empty or invalid |
| u104 | ERR-PROJECT-NOT-FOUND | Specified project does not exist |
| u105 | ERR-ALREADY-VOTED | Member has already voted in this project |
| u106 | ERR-VOTING-CLOSED | Voting period has ended or not started |
| u107 | ERR-VOTING-ACTIVE | Voting is still in progress |
| u108 | ERR-INSUFFICIENT-REPUTATION | Member lacks required reputation |
| u109 | ERR-SUBMISSION-NOT-FOUND | Specified submission does not exist |
| u110 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u111 | ERR-PROJECT-NOT-ACTIVE | Project is not in active state |
| u112 | ERR-SUBMISSION-PERIOD-CLOSED | Submission deadline has passed |
| u113 | ERR-ALREADY-SUBMITTED | Artist already submitted to this project |

### Project Status Values

| Value | Status | Description |
|-------|--------|-------------|
| u1 | SUBMISSION | Accepting artwork submissions |
| u2 | VOTING | Voting period active |
| u3 | COMPLETED | Project finalized with winner |
| u4 | CANCELLED | Project cancelled |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/ArtDAO.git
cd ArtDAO
```

2. Install dependencies:
```bash
cd ArtDAO_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
# or using vitest
npm test
```

### Project Structure

```
ArtDAO/
├── ArtDAO_contract/
│   ├── contracts/
│   │   └── ArtDAO.clar          # Main smart contract
│   ├── tests/                    # Test files
│   ├── settings/                 # Deployment configurations
│   ├── Clarinet.toml            # Clarinet configuration
│   ├── package.json             # Node.js dependencies
│   ├── tsconfig.json            # TypeScript configuration
│   └── vitest.config.js         # Test runner configuration
└── README.md                     # This file
```

## Usage Examples

### Register as a Member

```clarity
;; Register with your portfolio URI
(contract-call? .ArtDAO register-member u"https://portfolio.example.com/artist123")
```

### Create a Creative Project

```clarity
;; Create a project with 100 STX award, 1000 blocks for submissions, 500 blocks for voting
(contract-call? .ArtDAO create-project
    u"Digital Art Contest 2024"
    u"Create an original digital artwork representing the future of decentralized communities"
    u100000000  ;; 100 STX in microSTX
    u1000       ;; Submission period in blocks
    u500        ;; Voting period in blocks
)
```

### Fund a Project

```clarity
;; Add 50 STX to project #1
(contract-call? .ArtDAO fund-project u1 u50000000)
```

### Submit Artwork

```clarity
;; Submit artwork to project #1
(contract-call? .ArtDAO submit-artwork
    u1
    u"ipfs://QmYourArtworkHash"
    u"A vibrant representation of decentralized governance through abstract forms"
)
```

### Start Voting Phase

```clarity
;; Transition project #1 to voting (after submission deadline)
(contract-call? .ArtDAO start-voting u1)
```

### Vote for a Submission

```clarity
;; Vote for submission #3
(contract-call? .ArtDAO vote-for-submission u3)
```

### Finalize Project and Award Winner

```clarity
;; Finalize project #1 with submission #3 as winner
(contract-call? .ArtDAO finalize-project u1 u3)
```

### Query Functions

```clarity
;; Get member profile
(contract-call? .ArtDAO get-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get project details
(contract-call? .ArtDAO get-project u1)

;; Get submission details
(contract-call? .ArtDAO get-submission u1)

;; Check vote weight for a member
(contract-call? .ArtDAO get-vote-weight 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get treasury balance
(contract-call? .ArtDAO get-treasury-balance)

;; Check if member voted in project
(contract-call? .ArtDAO has-voted-in-project 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)
```

## Contract Functions

### Membership Functions

| Function | Type | Description |
|----------|------|-------------|
| `register-member` | Public | Register as a new DAO member with portfolio URI |
| `update-portfolio` | Public | Update member's portfolio URI |
| `deactivate-membership` | Public | Deactivate membership (self-service) |
| `get-member` | Read-only | Get member profile by address |
| `get-reputation` | Read-only | Get member's reputation score |
| `check-is-member` | Read-only | Check if address is an active member |
| `get-total-members` | Read-only | Get total active member count |

### Project Functions

| Function | Type | Description |
|----------|------|-------------|
| `create-project` | Public | Create a new creative project/award |
| `fund-project` | Public | Fund a project with STX |
| `cancel-project` | Public | Cancel a project (owner/creator only) |
| `get-project` | Read-only | Get project details by ID |
| `get-next-project-id` | Read-only | Get the next project ID to be assigned |
| `get-project-status-name` | Read-only | Get human-readable status name |

### Submission Functions

| Function | Type | Description |
|----------|------|-------------|
| `submit-artwork` | Public | Submit artwork to a project |
| `get-submission` | Read-only | Get submission details by ID |
| `get-artist-submission` | Read-only | Get submission ID for artist in project |
| `get-next-submission-id` | Read-only | Get the next submission ID |

### Voting Functions

| Function | Type | Description |
|----------|------|-------------|
| `start-voting` | Public | Transition project to voting phase |
| `vote-for-submission` | Public | Cast reputation-weighted vote |
| `get-vote` | Read-only | Get vote details for voter/submission |
| `get-vote-weight` | Read-only | Calculate vote weight for member |
| `has-voted-in-project` | Read-only | Check if member voted in project |

### Award Functions

| Function | Type | Description |
|----------|------|-------------|
| `finalize-project` | Public | Finalize project and distribute award |
| `get-treasury-balance` | Read-only | Get current treasury balance |

### Administrative Functions

| Function | Type | Description |
|----------|------|-------------|
| `grant-reputation` | Public | Grant reputation to member (owner only) |
| `set-dao-active` | Public | Toggle DAO active status (owner only) |
| `is-dao-active` | Read-only | Check if DAO is active |

## Deployment Guide

### Local Development (Devnet)

1. Start the local Stacks devnet:
```bash
cd ArtDAO_contract
clarinet devnet start
```

2. Deploy the contract:
```bash
clarinet deployments apply -p devnet
```

3. Interact with the contract using the Clarinet console:
```bash
clarinet console
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Ensure you have testnet STX for deployment fees

3. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Review all contract code and ensure thorough testing

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

**Important**: Mainnet deployment is irreversible. Ensure comprehensive testing on devnet and testnet before proceeding.

## Security Notes

### Access Control
- Contract owner is set to the deployer address (`tx-sender` at deployment)
- Only active members can participate in submissions and voting
- Reputation thresholds prevent sybil attacks on governance
- Project creators and contract owner can cancel projects

### Financial Security
- STX transfers use `as-contract` pattern for proper fund management
- Treasury balance is tracked internally for transparency
- Award distribution only occurs after voting deadline passes
- Funds are held in contract until explicit finalization

### Voting Integrity
- One vote per member per project enforced by `project-votes` map
- Vote weights are calculated at voting time based on current reputation
- Voting deadlines are enforced by block height comparison
- Both raw and weighted votes are recorded for transparency

### Known Considerations
- Contract owner has elevated privileges (reputation grants, DAO toggle)
- No mechanism for reputation decay is implemented in v1.0.0 (constant defined but not used)
- Winning submission must be manually specified in `finalize-project`
- No automated winner determination based on vote counts

### Recommendations
- Consider implementing multi-sig for owner functions in production
- Implement off-chain indexing for complex queries
- Add events/prints for better transaction monitoring
- Consider implementing automated winner selection based on weighted votes
- Regular security audits before mainnet deployment

### Best Practices for Users
- Verify project deadlines before submitting artwork
- Ensure sufficient reputation before attempting to vote or create projects
- Use IPFS or similar decentralized storage for artwork URIs
- Keep portfolio URI updated with current work

## License

This project is open source. Please refer to the LICENSE file for detailed licensing information.

---

Built on [Stacks](https://stacks.co) using [Clarity](https://clarity-lang.org) smart contracts.
