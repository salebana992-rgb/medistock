MediStock is a decentralized hospital supply management system built on the Stacks blockchain using Clarity smart contracts. The system provides transparent, immutable tracking of critical medical supplies, enabling hospitals to monitor inventory levels, log consumption, manage restocking, and maintain audit trails.

## Features

### Core Functionality
- **Inventory Tracking**: Real-time monitoring of medical supply quantities
- **Supply Registration**: Add new medical supplies to the system
- **Consumption Logging**: Record when supplies are used with timestamp and user tracking
- **Restocking Management**: Update inventory levels when new supplies arrive
- **Emergency Alerts**: Flag supplies when they reach critical low levels
- **Audit Trail**: Immutable record of all supply movements and transactions

### Supply Categories
- Medications (antibiotics, painkillers, vaccines)
- Medical Equipment (syringes, masks, gloves)
- Surgical Supplies (bandages, sutures, gauze)
- Diagnostic Tools (test kits, reagents)

## Smart Contract Structure

### Main Contract: `medistock.clar`
The primary contract handles all supply management operations including:
- Supply registration and inventory management
- Consumption tracking with user accountability
- Restocking operations with approval controls
- Emergency threshold monitoring
- Administrative functions for authorized personnel

## Data Types

### Supply Item
```clarity
{
  supply-id: uint,
  name: (string-ascii 50),
  category: (string-ascii 20),
  current-quantity: uint,
  min-threshold: uint,
  unit-cost: uint,
  expiration-date: uint,
  supplier: (string-ascii 30),
  location: (string-ascii 30),
  last-updated: uint
}
```

### Usage Record
```clarity
{
  usage-id: uint,
  supply-id: uint,
  quantity-used: uint,
  used-by: principal,
  timestamp: uint,
  reason: (string-ascii 100)
}
```

## Key Functions

### Administrative Functions
- `register-supply`: Add new medical supplies to inventory
- `update-threshold`: Modify minimum stock levels
- `authorize-user`: Grant access permissions to hospital staff

### Inventory Management
- `restock-supply`: Add new stock when supplies arrive
- `consume-supply`: Record usage and update quantities
- `check-supply-status`: Get current inventory information
- `get-low-stock-alerts`: List supplies below threshold

### Monitoring & Reporting
- `get-usage-history`: Retrieve consumption records
- `get-supply-details`: Get comprehensive supply information
- `check-expiring-supplies`: Monitor supplies nearing expiration

## Usage Examples

### Register a New Supply
```clarity
(register-supply 
  "Surgical Masks N95" 
  "PPE" 
  1000 
  100 
  u250 
  u1702944000 
  "3M Healthcare" 
  "Storage Room A")
```

### Record Supply Consumption
```clarity
(consume-supply u1 u50 "Emergency surgery - Patient #4521")
```

### Restock Supplies
```clarity
(restock-supply u1 u500 "Weekly delivery from 3M")
```

## Security Features

- **Access Control**: Only authorized hospital personnel can modify inventory
- **Supply Validation**: Prevents invalid operations (negative quantities, non-existent supplies)
- **Immutable Records**: All transactions are permanently recorded on the blockchain
- **Emergency Protocols**: Automatic alerts for critical supply shortages

## Installation & Deployment

1. Clone the repository
2. Install Clarinet: `npm install -g @hirosystems/clarinet-cli`
3. Run tests: `clarinet test`
4. Deploy to testnet: `clarinet deploy --testnet`

## Testing

The system includes comprehensive tests covering:
- Supply registration and validation
- Inventory updates and consumption tracking
- Access control and authorization
- Emergency threshold monitoring
- Error handling for edge cases

## Contributing

Please read our contributing guidelines and submit pull requests for any improvements.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contact

For questions or support regarding MediStock, please contact the development team.