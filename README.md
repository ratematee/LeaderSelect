# LeaderSelect

Executive appointment protocol with stakeholder consensus on the Stacks blockchain.

## Overview

LeaderSelect is a decentralized smart contract that enables stakeholders to propose, vote on, and appoint executives through a transparent consensus-based voting mechanism. Built on Stacks using Clarity, this protocol ensures democratic decision-making for executive appointments within decentralized organizations.

## Features

- **Stakeholder Registration**: Open registration system for stakeholders with owner management capabilities
- **Proposal Creation**: Stakeholders can propose executive candidates with descriptive context
- **Democratic Voting**: One-stakeholder-one-vote system with clear yes/no voting options
- **Quorum-Based Consensus**: Requires 51% stakeholder participation for valid decisions
- **Proposal Execution**: Automatic executive appointment after successful vote completion
- **Executive History Tracking**: Maintains immutable record of all executive appointments
- **Time-Bound Voting**: 1440 block voting period (approximately 10 days)
- **Vote Transparency**: Public read-only functions for complete voting record access
- **Owner Controls**: Contract owner can manage stakeholders and remove executives if needed

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3.0
- **Voting Period**: 1440 blocks (~10 days, assuming 10-minute blocks)
- **Quorum Requirement**: 51% of registered stakeholders
- **Consensus Model**: Simple majority of votes cast (yes > no)

### Smart Contract Details

- **Contract Name**: LeaderSelect
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16.0.0 or higher (for development tools)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd LeaderSelect
```

2. Navigate to the contract directory:
```bash
cd LeaderSelect_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register as a Stakeholder

```clarity
(contract-call? .LeaderSelect register-stakeholder)
```

### Create an Executive Proposal

```clarity
(contract-call? .LeaderSelect propose-executive
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "Proposing Jane Doe as Chief Technology Officer")
```

### Vote on a Proposal

Vote in favor (true) or against (false):

```clarity
;; Vote yes
(contract-call? .LeaderSelect vote u1 true)

;; Vote no
(contract-call? .LeaderSelect vote u1 false)
```

### Execute a Passed Proposal

After the voting period ends and quorum is reached:

```clarity
(contract-call? .LeaderSelect execute-proposal u1)
```

### Query Current Executive

```clarity
(contract-call? .LeaderSelect get-current-executive)
```

### Check Proposal Status

```clarity
(contract-call? .LeaderSelect get-proposal u1)
```

### Verify if Proposal Passed

```clarity
(contract-call? .LeaderSelect has-proposal-passed u1)
```

## Contract Functions Documentation

### Public Functions

#### register-stakeholder
```clarity
(define-public (register-stakeholder))
```
Registers the transaction sender as a stakeholder. Only unregistered addresses can call this function.

**Returns**: `(ok true)` on success

**Errors**:
- `ERR-NOT-AUTHORIZED (u100)`: Address is already a stakeholder

#### remove-stakeholder
```clarity
(define-public (remove-stakeholder (stakeholder principal)))
```
Removes a stakeholder from the registry. Only callable by contract owner.

**Parameters**:
- `stakeholder`: Principal address to remove

**Returns**: `(ok true)` on success

**Errors**:
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not contract owner
- `ERR-NOT-STAKEHOLDER (u106)`: Address is not a stakeholder

#### propose-executive
```clarity
(define-public (propose-executive (candidate principal) (description (string-ascii 256))))
```
Creates a new proposal to appoint an executive candidate. Only stakeholders can create proposals.

**Parameters**:
- `candidate`: Principal address of the proposed executive
- `description`: ASCII string (max 256 characters) describing the proposal

**Returns**: `(ok proposal-id)` with the new proposal ID

**Errors**:
- `ERR-NOT-STAKEHOLDER (u106)`: Caller is not a registered stakeholder

#### vote
```clarity
(define-public (vote (proposal-id uint) (support bool)))
```
Casts a vote on an active proposal. Each stakeholder can vote once per proposal.

**Parameters**:
- `proposal-id`: ID of the proposal to vote on
- `support`: `true` for yes, `false` for no

**Returns**: `(ok true)` on success

**Errors**:
- `ERR-NOT-STAKEHOLDER (u106)`: Caller is not a registered stakeholder
- `ERR-ALREADY-VOTED (u101)`: Caller has already voted on this proposal
- `ERR-PROPOSAL-NOT-FOUND (u102)`: Proposal ID does not exist
- `ERR-PROPOSAL-EXPIRED (u103)`: Voting period has ended
- `ERR-PROPOSAL-ALREADY-EXECUTED (u104)`: Proposal has been executed

#### execute-proposal
```clarity
(define-public (execute-proposal (proposal-id uint)))
```
Executes a passed proposal, appointing the candidate as executive. Can only be called after the voting period ends, if quorum is reached and yes votes exceed no votes.

**Parameters**:
- `proposal-id`: ID of the proposal to execute

**Returns**: `(ok candidate-principal)` with the appointed executive's address

**Errors**:
- `ERR-PROPOSAL-NOT-FOUND (u102)`: Proposal ID does not exist
- `ERR-PROPOSAL-ALREADY-EXECUTED (u104)`: Proposal has already been executed
- `ERR-PROPOSAL-EXPIRED (u103)`: Voting period is still active
- `ERR-INSUFFICIENT-VOTES (u105)`: Quorum not reached or yes votes do not exceed no votes

#### remove-executive
```clarity
(define-public (remove-executive))
```
Removes the current executive. Only callable by contract owner.

**Returns**: `(ok true)` on success

**Errors**:
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not contract owner

### Read-Only Functions

#### get-current-executive
```clarity
(define-read-only (get-current-executive))
```
Returns the currently appointed executive.

**Returns**: `(optional principal)` - `some` with principal if executive exists, `none` otherwise

#### get-proposal
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieves full details of a proposal.

**Returns**: Optional tuple containing proposal data or `none` if not found

#### get-proposal-count
```clarity
(define-read-only (get-proposal-count))
```
Returns the total number of proposals created.

**Returns**: `uint`

#### get-stakeholder-count
```clarity
(define-read-only (get-stakeholder-count))
```
Returns the total number of registered stakeholders.

**Returns**: `uint`

#### is-stakeholder
```clarity
(define-read-only (is-stakeholder (address principal)))
```
Checks if an address is a registered stakeholder.

**Returns**: `bool`

#### has-voted
```clarity
(define-read-only (has-voted (proposal-id uint) (voter principal)))
```
Checks if a specific voter has voted on a proposal.

**Returns**: `bool`

#### get-vote
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Retrieves the vote details for a specific voter on a proposal.

**Returns**: Optional tuple with vote information or `none`

#### get-executive-history
```clarity
(define-read-only (get-executive-history (executive principal)))
```
Retrieves appointment history for a specific executive.

**Returns**: Optional tuple with appointment details or `none`

#### has-proposal-passed
```clarity
(define-read-only (has-proposal-passed (proposal-id uint)))
```
Checks if a proposal has met the requirements to pass (quorum reached and yes > no).

**Returns**: `bool`

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .LeaderSelect register-stakeholder)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on Stacks Explorer

## Security Notes

### Audit Recommendations

This contract should undergo a professional security audit before mainnet deployment. Key areas to review:

- **Access Control**: Verify contract owner privileges are appropriate
- **Voting Logic**: Ensure vote counting and quorum calculations are accurate
- **Proposal Lifecycle**: Confirm proposals cannot be manipulated after creation
- **Reentrancy**: Review all state changes for potential vulnerabilities

### Known Considerations

1. **Centralization Risk**: Contract owner has privileged functions (remove-stakeholder, remove-executive). Consider implementing multi-sig or DAO governance for production use.

2. **Voting Period**: The 1440-block period assumes 10-minute block times. Actual times may vary based on network conditions.

3. **Stakeholder Registration**: Currently open registration. Consider implementing whitelist or application process for production environments.

4. **Vote Finality**: Once a vote is cast, it cannot be changed. Ensure stakeholders understand this before voting.

5. **No Token-Weighted Voting**: Current implementation uses one-stakeholder-one-vote. For token-weighted voting, significant modifications are required.

6. **Proposal Execution**: Anyone can execute a passed proposal after the voting period. Consider restricting this to specific roles if needed.

### Best Practices

- Always verify proposal details before voting
- Monitor active proposals regularly
- Ensure stakeholder count reflects actual active participants
- Test thoroughly on testnet before mainnet deployment
- Implement monitoring for proposal creation and execution events
- Consider implementing proposal cancellation mechanism for emergencies
- Document all stakeholder addresses and maintain off-chain records

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-ALREADY-VOTED | Stakeholder has already voted on this proposal |
| u102 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u103 | ERR-PROPOSAL-EXPIRED | Proposal voting period has ended or not ended (context-dependent) |
| u104 | ERR-PROPOSAL-ALREADY-EXECUTED | Proposal has already been executed |
| u105 | ERR-INSUFFICIENT-VOTES | Quorum not reached or insufficient yes votes |
| u106 | ERR-NOT-STAKEHOLDER | Address is not a registered stakeholder |
| u107 | ERR-ALREADY-EXECUTIVE | Address is already appointed as executive (reserved) |

## Development

### Project Structure

```
LeaderSelect_contract/
├── contracts/
│   └── LeaderSelect.clar       # Main smart contract
├── settings/
│   ├── Devnet.toml             # Devnet configuration
│   ├── Testnet.toml            # Testnet configuration
│   └── Mainnet.toml            # Mainnet configuration
├── Clarinet.toml               # Clarinet project configuration
├── package.json                # Node.js dependencies
└── tsconfig.json               # TypeScript configuration
```

### Testing

Create test files in the `tests/` directory:

```bash
clarinet test
```

### Local Development

Use Clarinet console for interactive development:

```bash
clarinet console
```

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

Please specify your license here.

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain for transparent and decentralized executive governance.
