## Overview

This smart contract provides a comprehensive system for non-governmental organizations to track donations, supplies, and their distribution to beneficiaries. The platform records every step of the supply chain journey, from initial donation pledges to final delivery confirmations.

## Core Features

### Donor Management
- Register verified donors with organizational details
- Track donation history and contribution patterns
- Maintain donor reputation scores based on fulfillment rates

### Supply Chain Tracking
- Record detailed supply information including type, quantity, and origin
- Track supplies through multiple checkpoints (warehouse, transit, distribution center)
- Monitor real-time location and custody changes
- Document handling conditions and storage requirements

### Beneficiary Registry
- Maintain secure beneficiary records with eligibility verification
- Track distributions to prevent duplicate aid
- Record beneficiary feedback and acknowledgment

### Verification System
- Multi-level authorization for supply movements
- NGO staff verification at each checkpoint
- Timestamped chain of custody documentation

### Analytics & Reporting
- Donation efficiency metrics
- Supply movement timelines
- Distribution coverage statistics
- Donor contribution summaries

## Data Structures

### Donors
- Unique identifier
- Organization name and contact
- Total donations pledged vs. delivered
- Verification status
- Reputation score

### Supplies
- Supply ID and tracking number
- Category (food, medicine, clothing, equipment)
- Quantity and unit measurements
- Current location and status
- Source donor and destination beneficiary
- Movement history

### Beneficiaries
- Beneficiary ID
- Location and demographic data
- Eligibility verification
- Aid received history
- Needs assessment

### Checkpoints
- Geographic coordinates
- Facility type (warehouse, distribution center, field location)
- Operating organization
- Capacity metrics

## Access Control

The contract enforces role-based permissions:
- **Contract Owner**: Full system administration
- **Verified Donors**: Can pledge and track their donations
- **NGO Staff**: Can update supply status and verify movements
- **Auditors**: Read-only access to full supply chain data

## Supply States

1. **Pledged**: Donor commits to providing supplies
2. **Received**: Physical supplies arrive at initial facility
3. **In-Storage**: Supplies stored at warehouse or depot
4. **In-Transit**: Supplies actively being transported
5. **At-Distribution**: Supplies ready for final distribution
6. **Delivered**: Supplies received by beneficiaries
7. **Verified**: Beneficiary confirms receipt

## Security Features

- Immutable audit trail for all transactions
- Authorized-only status updates
- Validation checks at each state transition
- Protection against double-distribution
- Timestamp verification for logical sequence

## Usage Workflow

1. Donor registers and pledges supplies
2. NGO creates supply record upon physical receipt
3. Staff logs supplies into warehouse checkpoint
4. Transport begins with in-transit status update
5. Supplies arrive at distribution center
6. Distribution to beneficiaries is recorded
7. Beneficiaries acknowledge receipt
8. System updates all metrics and analytics

## Benefits

- **Transparency**: Every stakeholder can trace supply movements
- **Accountability**: Clear responsibility at each checkpoint
- **Efficiency**: Identify bottlenecks and optimize distribution
- **Trust**: Donors see exactly where their contributions go
- **Prevention**: Stop diversion and ensure aid reaches intended recipients
- **Compliance**: Meet regulatory and reporting requirements automatically

## Technical Requirements

- Clarity smart contract language
- Clarinet development environment
- Stacks blockchain for deployment

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Launch console for interaction
clarinet console
```

## Contract Functions

### Public Functions
- `register-donor`: Add new donor to system
- `pledge-donation`: Record donation commitment
- `create-supply`: Initialize new supply in system
- `update-supply-location`: Move supply through checkpoints
- `register-beneficiary`: Add beneficiary to registry
- `record-distribution`: Document delivery to beneficiary
- `verify-delivery`: Beneficiary confirms receipt
- `add-checkpoint`: Create new tracking location

### Read-Only Functions
- `get-donor-info`: Retrieve donor details
- `get-supply-status`: Check current supply state
- `get-beneficiary-history`: View aid received by beneficiary
- `get-supply-journey`: Trace complete supply movement history
- `get-donor-statistics`: Calculate donor contribution metrics
- `get-checkpoint-details`: View checkpoint information

## License

MIT License - Open source for humanitarian purposes
