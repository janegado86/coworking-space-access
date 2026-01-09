A blockchain-based pay-as-you-go access control system for physical coworking hubs, leveraging NFT technology for secure entry management and flexible membership options.

## Overview

This system enables workspace operators to manage physical space access through blockchain-verified NFT passes. Members purchase or earn access passes that grant time-based or visit-based entry to coworking locations. The smart contract handles pass issuance, access verification, expiration management, and revenue collection.

## Core Features

### Access Pass Management
- **NFT-Based Entry Passes**: Each access pass is represented as a unique NFT with embedded metadata
- **Multiple Pass Types**: Support for hourly, daily, weekly, and monthly access configurations
- **Flexible Pricing**: Operators can adjust pricing for different pass durations and access tiers
- **Automatic Expiration**: Time-based passes expire automatically based on blockchain timestamps

### Space Operations
- **Multi-Location Support**: Manage multiple coworking locations within a single contract
- **Capacity Management**: Set and enforce maximum occupancy limits per location
- **Access Verification**: Real-time validation of pass ownership and validity during entry
- **Revenue Tracking**: Transparent recording of all payments and access fees

### User Capabilities
- **Purchase Passes**: Buy access passes directly using STX tokens
- **Transfer Passes**: Gift or transfer unused passes to other users
- **Check Status**: Query current pass validity and remaining access time
- **Access History**: View complete history of space usage and transactions

## Technical Architecture

### Smart Contract Components
- **Pass Registry**: Central ledger tracking all issued passes and their attributes
- **Location Manager**: Database of registered coworking spaces and their properties
- **Access Controller**: Verification engine for entry authorization
- **Payment Processor**: Handles STX token transactions and revenue distribution
- **Metadata Storage**: Stores pass details including duration, type, and restrictions

## Usage Scenarios

### For Workspace Operators
1. Register coworking locations with capacity and pricing details
2. Configure pass types and durations available for purchase
3. Update pricing dynamically based on demand
4. Monitor occupancy and revenue in real-time
5. Deactivate or modify location settings as needed

### For Workspace Members
1. Browse available coworking locations and pass options
2. Purchase appropriate pass type using STX tokens
3. Present pass NFT at physical location for verification
4. System validates ownership and checks expiration status
5. Gain entry if pass is valid and location has capacity

### For System Administrators
1. Deploy and initialize contract with base configuration
2. Add trusted operators for location management
3. Set global parameters like minimum pass duration
4. Emergency controls for pausing operations if needed

## Security Model

- **Ownership Verification**: Only pass owners can use their access rights
- **Non-Transferable Active Passes**: Passes in use cannot be transferred mid-session
- **Expiration Enforcement**: Automatic validation prevents expired pass usage
- **Operator Authorization**: Only authorized operators can modify location settings
- **Payment Security**: All transactions are atomic and verified on-chain

## Data Structures

### Pass NFT Attributes
- Unique pass identifier
- Owner principal
- Associated location ID
- Pass type and duration
- Purchase timestamp
- Expiration timestamp
- Usage count
- Active status

### Location Properties
- Location identifier
- Operator principal
- Physical capacity limit
- Current occupancy count
- Hourly/daily/weekly/monthly rates
- Active status
- Creation timestamp

## Development Setup

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Clarity language understanding

### Local Testing
```bash
clarinet check
clarinet test
clarinet console
```

### Contract Deployment
1. Configure network settings in `Clarinet.toml`
2. Set deployment parameters
3. Deploy using Clarinet deployment plans

## Economic Model

The system uses STX tokens for all transactions. Revenue flows directly to location operators, with optional platform fees configurable by contract owner. Dynamic pricing allows operators to adjust rates based on demand, time of day, or promotional periods.

## Extensibility

Future enhancements can include:
- Subscription-based recurring passes
- Loyalty rewards for frequent users
- Integration with IoT door locks for automated entry
- Booking reservations for specific desks or rooms
- Corporate bulk pass purchases
- Referral programs and discounts

## License

This project is provided as-is for workspace access management implementations.
