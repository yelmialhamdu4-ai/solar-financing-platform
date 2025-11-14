
A decentralized platform enabling residents to collectively fund and benefit from local solar energy projects through crypto-backed financing.

## Overview

This smart contract establishes a community-driven solar project financing system where residents can pool resources to fund solar installations in their area. Contributors receive proportional benefits from the energy production, creating a sustainable model for renewable energy adoption.

## Core Features

### Project Management
- Project creation with detailed specifications (location, capacity, funding goals)
- Multi-phase project lifecycle (Funding, Active, Completed, Cancelled)
- Transparent tracking of installation progress and energy production

### Contribution System
- Flexible funding contributions from community members
- Automatic share calculation based on contribution percentage
- Contributor registry with complete investment history
- Refund mechanism for cancelled projects

### Energy Production Tracking
- Monthly energy output recording
- Distribution of energy credits to contributors
- Lifetime production statistics per project

### Reward Distribution
- Proportional reward allocation based on share ownership
- Automated distribution to all project contributors
- Individual balance tracking and withdrawal system

### Governance
- Project approval/cancellation authority
- Production verification and recording
- Platform configuration management

## Key Functions

### For Project Initiators
- `create-project`: Register new solar installation proposals
- `cancel-project`: Cancel projects that haven't reached funding goals

### For Contributors
- `contribute-to-project`: Fund solar projects with STX
- `claim-refund`: Recover funds from cancelled projects
- `withdraw-rewards`: Extract earned energy credits

### For Platform Administrators
- `approve-project`: Validate and activate funded projects
- `record-energy-production`: Log monthly production data
- `distribute-rewards`: Allocate energy credits to contributors

### For Everyone
- `get-project-details`: View project information
- `get-contributor-share`: Check ownership percentage
- `get-total-energy-produced`: Access production history
- `get-contributor-balance`: View available rewards

## Data Structures

### Project Record
- Project ID, name, location
- Funding goal and amount raised
- Installation capacity (kW)
- Current status
- Owner and creation timestamp
- Energy production totals

### Contribution Record
- Amount invested
- Share percentage
- Contribution timestamp

### Energy Production Record
- Monthly output in kWh
- Recording timestamp
- Verifier principal

## Platform Parameters

- Minimum project funding goal: 10,000 STX
- Maximum project funding goal: 1,000,000 STX
- Minimum contribution: 100 STX
- Project funding deadline: 90 days

## Security Considerations

- Only project owners can cancel their projects
- Only platform owner can approve projects and record production
- Contributors can only claim refunds from cancelled projects
- Rewards can only be withdrawn by the entitled contributor
- All financial transactions are transparent and verifiable

## Usage Flow

1. **Project Creation**: Local resident creates solar project proposal
2. **Community Funding**: Residents contribute STX to reach funding goal
3. **Project Approval**: Platform validates and approves funded project
4. **Installation**: Solar panels installed (off-chain activity)
5. **Production Recording**: Monthly energy output logged on-chain
6. **Reward Distribution**: Platform distributes energy credits
7. **Benefit Claiming**: Contributors withdraw their earned rewards

## Contract Error Codes

- `u100`: Unauthorized access
- `u101`: Project not found
- `u102`: Invalid project status
- `u103`: Funding goal not met
- `u104`: Contribution below minimum
- `u105`: Project deadline expired
- `u106`: Invalid amount
- `u107`: No contribution found
- `u108`: Insufficient balance
- `u109`: Invalid project parameters
- `u110`: Transfer failed

## Technical Specifications

- **Language**: Clarity
- **Network**: Stacks Blockchain
- **Token**: STX (native)
- **Storage**: On-chain data maps
- **Access Control**: Role-based (owner, contributors)

## Future Enhancements

Potential additions (not included in current version):
- Multi-token support for contributions
- Automated reward distribution schedules
- Community voting on project approvals
- Secondary market for share trading
- Integration with IoT energy meters
- Insurance mechanisms for project failures

## License

This smart contract is provided as-is for community solar financing purposes.
