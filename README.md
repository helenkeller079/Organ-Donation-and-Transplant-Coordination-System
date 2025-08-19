# Organ Donation and Transplant Coordination System

A comprehensive blockchain-based system for managing organ donation, transplant coordination, and post-transplant monitoring using Clarity smart contracts on the Stacks blockchain.

## Overview

This system provides a transparent, secure, and efficient platform for organ donation and transplant coordination. It consists of five interconnected smart contracts that handle different aspects of the organ donation and transplant process.

## System Architecture

### Smart Contracts

1. **Donor Registration Contract** (`donor-registration.clar`)
    - Manages organ donor registration and consent documentation
    - Stores donor medical information and organ availability
    - Handles consent verification and donor status updates

2. **Organ Inventory Contract** (`organ-inventory.clar`)
    - Tracks available organs and their medical characteristics
    - Manages organ quality assessments and viability timelines
    - Coordinates organ harvesting and preservation status

3. **Waiting List Contract** (`waiting-list.clar`)
    - Manages transplant waiting lists by organ type and priority
    - Implements fair allocation algorithms based on medical urgency
    - Tracks patient medical compatibility and waiting time

4. **Transplant Coordination Contract** (`transplant-coordination.clar`)
    - Facilitates secure communication between transplant centers
    - Manages organ matching and allocation processes
    - Coordinates transplant scheduling and logistics

5. **Monitoring Contract** (`monitoring.clar`)
    - Tracks post-transplant outcomes and patient recovery
    - Manages follow-up care scheduling and medical data
    - Provides analytics for system improvement

## Key Features

- **Transparent Allocation**: Fair and transparent organ allocation based on medical criteria
- **Secure Communication**: Encrypted communication between healthcare providers
- **Immutable Records**: Blockchain-based record keeping for audit trails
- **Real-time Tracking**: Live updates on organ availability and patient status
- **Compliance**: Built-in compliance with medical regulations and privacy requirements

## Data Privacy and Security

- All sensitive medical data is encrypted and access-controlled
- Only authorized healthcare providers can access patient information
- Audit trails are maintained for all system interactions
- Compliance with HIPAA and other medical privacy regulations

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm for testing
- Stacks wallet for contract deployment

### Installation

\`\`\`bash
# Clone the repository
git clone <repository-url>
cd organ-donation-system

# Install dependencies
npm install

# Run tests
npm test

# Deploy contracts (testnet)
clarinet deploy --testnet
\`\`\`

### Testing

The system includes comprehensive tests using Vitest:

\`\`\`bash
# Run all tests
npm test

# Run specific test file
npm test donor-registration.test.js

# Run tests with coverage
npm run test:coverage
\`\`\`

## Contract Interactions

### Donor Registration
```clarity
;; Register as an organ donor
(contract-call? .donor-registration register-donor 
  {
    name: "John Doe",
    age: u35,
    blood-type: "O+",
    organs: (list "heart" "liver" "kidneys"),
    medical-history: "No significant history"
  })
