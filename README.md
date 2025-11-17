
A blockchain-based system for farmers to collectively own and schedule agricultural equipment. This smart contract enables multiple farmers to purchase machinery shares, reserve equipment time slots, track usage hours, and manage maintenance costs transparently.

## Overview

The Agricultural Machinery Co-Op contract provides a decentralized solution for farmers who want to share expensive equipment like tractors, harvesters, and irrigation systems. By pooling resources, farmers can access modern machinery without bearing the full cost individually.

## Core Features

### Ownership Management
- Farmers purchase ownership shares in machinery assets
- Each machine has a defined total share count
- Ownership percentages determine voting rights and cost responsibilities
- Transfer shares between farmers with proper authorization

### Equipment Scheduling
- Reserve machinery for specific time blocks
- Prevent double-booking through automated validation
- View upcoming reservations and availability
- Cancel reservations with appropriate notice periods

### Usage Tracking
- Record actual hours used per farmer
- Track total machine hours for maintenance planning
- Calculate fair usage fees based on actual consumption
- Monitor equipment wear and tear patterns

### Maintenance & Costs
- Log maintenance activities and associated costs
- Distribute maintenance expenses proportionally among owners
- Track service history for each machine
- Schedule preventive maintenance based on usage thresholds

### Financial Management
- Collect usage fees from farmers
- Accumulate funds for repairs and replacements
- Distribute any surplus revenue to shareholders
- Transparent accounting of all transactions

## Contract Structure

The contract manages:
- **Machinery Registry**: Equipment catalog with specifications
- **Ownership Records**: Share distribution per machine
- **Reservation Calendar**: Time slot bookings
- **Usage Logs**: Historical usage data
- **Maintenance Records**: Service history and costs
- **Financial Accounts**: Balances and transactions

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet check
clarinet test
```

### Deployment

1. Review contract settings in `Clarinet.toml`
2. Deploy to devnet for testing
3. Configure initial machinery assets
4. Register farmer participants

## Usage Examples

### Register New Machinery
Add a tractor to the cooperative with share details and hourly rates.

### Purchase Shares
Farmers buy into machinery ownership with STX tokens.

### Make a Reservation
Book equipment for specific dates and time slots.

### Log Usage
Record actual hours used after completing farm work.

### Submit Maintenance
Report repairs and distribute costs among owners.

## Technical Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- Uses STX for financial transactions
- Integer-based time tracking (block heights)
- Immutable ownership and usage records

## Security Considerations

- Only machinery owners can make reservations
- Usage logs are append-only and immutable
- Share transfers require explicit authorization
- Administrative functions are access-controlled
- All financial transactions are transparent

## Future Enhancements

- Integration with IoT sensors for automatic usage tracking
- Insurance pool for equipment damage
- Reputation system for reliable farmers
- Multi-machine package reservations
- Seasonal pricing adjustments

## License

MIT License

## Contributing

Contributions welcome. Please submit issues and pull requests for improvements.
