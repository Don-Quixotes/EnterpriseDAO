# EnterpriseDAO

Enterprise governance protocol for organizational policy adoption and strategic planning determinations via stakeholder voting and execution timelocks.

## Overview

EnterpriseDAO is a decentralized governance smart contract built on the Stacks blockchain using Clarity. It enables organizations to implement transparent, time-locked decision-making processes where stakeholders can propose, vote on, and execute policy changes and strategic initiatives.

## Features

- **Stakeholder-Based Voting**: Weighted voting system where voting power is assigned to stakeholders
- **Proposal Management**: Create, vote on, and execute governance proposals
- **Configurable Governance Parameters**: Flexible voting periods, quorum requirements, and approval thresholds
- **Timelock Mechanism**: Enforced delay between proposal approval and execution for security
- **Multi-Status Proposal Lifecycle**: Track proposals through active, passed, rejected, executed, and expired states
- **Vote Tracking**: Comprehensive tracking of individual votes and voting power
- **Owner Controls**: Administrative functions for managing stakeholders and governance parameters
- **Proposal Cancellation**: Proposers and contract owners can cancel active proposals

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0

### Governance Parameters (Default Values)

| Parameter | Default Value | Description |
|-----------|--------------|-------------|
| Voting Period | 1440 blocks (~10 days) | Duration for active voting |
| Timelock Period | 144 blocks (~1 day) | Delay before execution |
| Quorum Threshold | 5000 basis points (50%) | Minimum participation required |
| Approval Threshold | 6000 basis points (60%) | Minimum approval for passage |

Note: Assumes 10-minute block times on Stacks blockchain.

### Proposal Status Constants

- `STATUS-ACTIVE (1)`: Proposal is open for voting
- `STATUS-PASSED (2)`: Proposal passed and in timelock
- `STATUS-REJECTED (3)`: Proposal failed to meet requirements
- `STATUS-EXECUTED (4)`: Proposal successfully executed
- `STATUS-EXPIRED (5)`: Proposal cancelled or expired

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Proposal not found |
| u102 | err-unauthorized | Unauthorized action |
| u103 | err-already-voted | Stakeholder already voted |
| u104 | err-proposal-expired | Voting period ended |
| u105 | err-proposal-not-passed | Proposal did not pass |
| u106 | err-timelock-active | Timelock period not yet expired |
| u107 | err-already-executed | Proposal already executed |
| u108 | err-invalid-threshold | Invalid threshold value |
| u109 | err-no-voting-power | No voting power assigned |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- [Node.js](https://nodejs.org/) (v18 or later)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EnterpriseDAO
```

2. Install dependencies:
```bash
cd EnterpriseDAO_contract
npm install
```

3. Initialize Clarinet (if needed):
```bash
clarinet integrate
```

### Running Tests

Execute the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Creating a Proposal

```clarity
(contract-call? .EnterpriseDAO create-proposal
  "Increase Marketing Budget"
  "Proposal to allocate additional 50,000 STX for Q2 marketing initiatives"
)
```

### Casting a Vote

Vote in favor of a proposal:
```clarity
(contract-call? .EnterpriseDAO vote u1 true)
```

Vote against a proposal:
```clarity
(contract-call? .EnterpriseDAO vote u1 false)
```

### Finalizing a Proposal

After voting period ends:
```clarity
(contract-call? .EnterpriseDAO finalize-proposal u1)
```

### Executing a Proposal

After timelock expires:
```clarity
(contract-call? .EnterpriseDAO execute-proposal u1)
```

### Querying Proposal Information

Get proposal details:
```clarity
(contract-call? .EnterpriseDAO get-proposal u1)
```

Check proposal status:
```clarity
(contract-call? .EnterpriseDAO get-proposal-status u1)
```

Get total votes:
```clarity
(contract-call? .EnterpriseDAO calculate-total-votes u1)
```

## Contract Functions Documentation

### Administrative Functions (Owner Only)

#### `set-voting-power`
Assigns or updates voting power for a stakeholder.

**Parameters:**
- `stakeholder` (principal): Address of the stakeholder
- `power` (uint): Voting power to assign

**Returns:** `(ok bool)`

**Example:**
```clarity
(contract-call? .EnterpriseDAO set-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100)
```

#### `set-voting-period`
Updates the voting period duration.

**Parameters:**
- `new-period` (uint): New voting period in blocks

**Returns:** `(ok bool)`

#### `set-timelock-period`
Updates the timelock period duration.

**Parameters:**
- `new-period` (uint): New timelock period in blocks

**Returns:** `(ok bool)`

#### `set-quorum-threshold`
Updates the minimum quorum requirement.

**Parameters:**
- `new-threshold` (uint): New threshold in basis points (max 10000)

**Returns:** `(ok bool)`

#### `set-approval-threshold`
Updates the approval percentage required.

**Parameters:**
- `new-threshold` (uint): New threshold in basis points (max 10000)

**Returns:** `(ok bool)`

### Public Functions

#### `create-proposal`
Creates a new governance proposal.

**Parameters:**
- `title` (string-ascii 100): Proposal title
- `description` (string-utf8 500): Detailed description

**Returns:** `(ok uint)` - Proposal ID

**Requirements:**
- Caller must have voting power > 0

#### `vote`
Casts a vote on an active proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal
- `vote-for` (bool): true for yes, false for no

**Returns:** `(ok bool)`

**Requirements:**
- Caller must have voting power > 0
- Proposal must be active
- Caller cannot have already voted
- Current block must be within voting period

#### `finalize-proposal`
Finalizes a proposal after voting ends, determining pass/fail status.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(ok bool)`

**Requirements:**
- Voting period must have ended
- Proposal must be in ACTIVE status
- Evaluates quorum and approval thresholds

#### `execute-proposal`
Executes a passed proposal after timelock expires.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(ok bool)`

**Requirements:**
- Proposal must have PASSED status
- Timelock period must have expired
- Proposal must not already be executed

#### `cancel-proposal`
Cancels an active proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(ok bool)`

**Requirements:**
- Caller must be proposal creator or contract owner
- Proposal must be in ACTIVE status

### Read-Only Functions

#### `get-proposal`
Retrieves complete proposal data.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(optional {...})` - Proposal object or none

#### `get-voting-power`
Gets voting power for a stakeholder.

**Parameters:**
- `stakeholder` (principal): Address to query

**Returns:** `uint` - Voting power (0 if none)

#### `get-vote`
Retrieves a specific vote record.

**Parameters:**
- `proposal-id` (uint): ID of the proposal
- `voter` (principal): Address of voter

**Returns:** `(optional {vote: bool, power: uint})`

#### `get-proposal-count`
Returns the total number of proposals created.

**Returns:** `(ok uint)`

#### `get-voting-period`
Returns the current voting period setting.

**Returns:** `(ok uint)`

#### `get-timelock-period`
Returns the current timelock period setting.

**Returns:** `(ok uint)`

#### `get-quorum-threshold`
Returns the current quorum threshold.

**Returns:** `(ok uint)`

#### `get-approval-threshold`
Returns the current approval threshold.

**Returns:** `(ok uint)`

#### `calculate-total-votes`
Calculates total votes (for + against) on a proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(ok uint)` or error

#### `get-proposal-status`
Returns the current status of a proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(ok uint)` - Status constant

#### `is-proposal-active`
Checks if a proposal is currently active for voting.

**Parameters:**
- `proposal-id` (uint): ID of the proposal
- `current-height` (uint): Current block height

**Returns:** `(ok bool)`

## Deployment Guide

### Local Development Deployment

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .EnterpriseDAO set-voting-power tx-sender u100)
```

### Testnet Deployment

1. Configure your deployment in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Initialize stakeholders:
```bash
clarinet deployments execute -c .EnterpriseDAO set-voting-power
```

### Mainnet Deployment

1. Verify contract thoroughly on testnet

2. Prepare mainnet configuration:
```bash
clarinet deployments generate --mainnet
```

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify deployment:
```bash
clarinet deployments check --mainnet
```

### Post-Deployment Configuration

After deployment, the contract owner should:

1. Assign voting power to initial stakeholders
2. Configure governance parameters if defaults are not suitable
3. Create initial test proposal to verify functionality
4. Document stakeholder addresses and voting power distribution

## Security Notes

### Timelock Protection

The timelock mechanism provides a security buffer between proposal approval and execution. This allows stakeholders to:
- Review passed proposals before execution
- Identify and respond to malicious proposals
- Exit the organization if they disagree with approved changes

**Default timelock: 144 blocks (~1 day)**

### Governance Attack Vectors

Be aware of the following risks:

1. **Vote Concentration**: If voting power is too concentrated, a small group can control decisions
   - **Mitigation**: Distribute voting power appropriately across stakeholders

2. **Low Participation**: Proposals may pass with minimal participation if quorum is too low
   - **Mitigation**: Set appropriate quorum thresholds (default 50%)

3. **Flash Governance**: Quick proposal creation and execution
   - **Mitigation**: Timelock delays execution; adequate voting periods

4. **Proposal Spam**: Malicious actors creating many proposals
   - **Mitigation**: Only stakeholders with voting power can create proposals

### Access Control

- **Owner Functions**: Only contract owner can modify governance parameters and assign voting power
- **Stakeholder Functions**: Only addresses with voting power can create proposals and vote
- **One Vote Per Stakeholder**: Each stakeholder can vote only once per proposal

### Best Practices

1. **Voting Power Distribution**: Carefully consider initial voting power allocation
2. **Parameter Tuning**: Adjust voting periods and thresholds based on organization needs
3. **Proposal Review**: Allow sufficient time for stakeholder review during voting period
4. **Execution Verification**: Verify proposal details before executing after timelock
5. **Regular Audits**: Monitor proposal activity and voting patterns
6. **Emergency Procedures**: Define off-chain procedures for critical situations

### Limitations

1. **Proposal Execution**: Current implementation marks proposals as executed but does not trigger automated actions. Production deployments should integrate specific execution logic based on proposal types.

2. **Stakeholder Registry**: The `get-all-stakeholders` function is simplified. Production systems should maintain a comprehensive stakeholder list.

3. **Vote Delegation**: This version does not support vote delegation. Consider adding delegation features for organizations requiring proxy voting.

4. **Proposal Amendments**: Once created, proposals cannot be amended. Create a new proposal for modified versions.

## License

ISC

## Contributing

Contributions are welcome. Please ensure all tests pass and add appropriate test coverage for new features.

## Support

For issues, questions, or contributions, please open an issue in the repository.

---

**Version**: 1.0.0
**Last Updated**: 2026-02-16
**Contract Language**: Clarity
**Blockchain**: Stacks
