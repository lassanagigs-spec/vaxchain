VaxChain is a blockchain-based vaccine supply chain verification system built on the Stacks blockchain using Clarity smart contracts. It provides immutable proof of vaccine logistics, tracking shipments from manufacturers through distributors to healthcare facilities, ensuring transparency and accountability in the vaccine supply chain.

## Features

- **Vaccine Batch Registration**: Manufacturers can register vaccine batches with detailed metadata
- **Supply Chain Tracking**: Track vaccines through multiple custody transfers
- **Temperature Monitoring**: Record temperature readings throughout transport
- **Quality Verification**: Verify vaccine integrity at each checkpoint
- **Access Control**: Role-based permissions for manufacturers, distributors, and healthcare facilities
- **Immutable Audit Trail**: Complete history of each vaccine batch stored on-chain
- **Shipment Management**: Create and track shipments with origin and destination details
- **Alert System**: Flag batches that fail quality checks or temperature thresholds

## Smart Contract Architecture

The system consists of a single comprehensive smart contract `vaxchain.clar` that manages:

1. **Batch Management**: Create and track vaccine batches
2. **Shipment Tracking**: Monitor vaccine movement through supply chain
3. **Temperature Logs**: Record environmental conditions during transport
4. **Quality Checks**: Validate vaccine integrity at checkpoints
5. **User Roles**: Manage permissions for different supply chain participants

## Data Structures

- **Vaccine Batches**: Batch ID, manufacturer, vaccine type, quantity, manufacturing date, expiry date
- **Shipments**: Shipment ID, batch ID, origin, destination, custody holder, status
- **Temperature Logs**: Batch ID, temperature readings, timestamp, location
- **Quality Checks**: Batch ID, inspector, passed/failed status, notes

## Getting Started

### Prerequisites

- [Clarinet CLI](https://docs.hiro.so/clarinet/getting-started) installed
- Node.js and npm (for testing)

### Installation

```bash
cd vaxchain
clarinet check
```

### Testing

```bash
clarinet test
```

## Usage

### Register a Vaccine Batch

Manufacturers register new vaccine batches with manufacturing details.

### Create Shipment

Initiate a shipment from one location to another in the supply chain.

### Record Temperature

Log temperature readings during transport to ensure cold chain compliance.

### Verify Quality

Healthcare facilities verify vaccine quality upon receipt.

### Transfer Custody

Transfer custody of vaccine shipments between supply chain participants.

## Security

- All operations require proper authorization based on user roles
- Immutable records prevent tampering with supply chain data
- Temperature and quality violations are permanently recorded

## License

MIT

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting.
