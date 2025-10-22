# Gig Economy Benefits Pool

A mutual aid system where gig workers automatically contribute small percentages from each job into shared pools for sick leave, equipment replacement, and emergency support.

## Overview

The Gig Economy Benefits Pool provides the safety net that traditional employment offers but adapted for the modern independent workforce. This system enables gig workers to pool resources democratically and access benefits when they need them most.

## Features

- **Automatic Micro-Contributions**: Seamless deductions from gig payments across multiple platforms
- **Tiered Contribution Levels**: Flexible contribution rates based on earnings and work categories
- **Democratic Governance**: Community-driven decision making for benefit rules and distribution criteria
- **Multi-Platform Integration**: Works with rideshare, delivery, freelance, and other gig platforms
- **Transparent Distribution**: Clear, fair criteria for benefit allocation
- **Emergency Support**: Quick access to funds for sick leave, equipment replacement, and emergencies
- **Fraud Prevention**: Peer verification and appeals processes protect the pool

## System Components

### Worker Contribution Tracker

Manages the contribution side of the mutual aid system:
- Tracks automatic micro-contributions from gig payments
- Maintains member eligibility and contribution histories
- Calculates benefit accrual rates based on participation
- Handles integration with multiple gig platforms
- Adjusts contributions based on work category risk profiles
- Manages member profiles and work classifications

### Mutual Aid Distribution

Handles the benefit distribution side:
- Distributes benefits based on transparent criteria
- Processes sick leave payments and emergency assistance
- Manages equipment replacement fund requests
- Implements fraud prevention through peer verification
- Provides appeals process for denied claims
- Tracks contribution history and emergency severity
- Enables community vouching for member claims

## How It Works

1. **Join the Pool**: Gig workers register and set their contribution preferences
2. **Automatic Contributions**: Small percentages are automatically deducted from each completed job
3. **Build Eligibility**: Regular contributions build up benefit eligibility over time
4. **Request Benefits**: When needed, members can request sick leave, emergency funds, or equipment replacement
5. **Community Verification**: Peers review and vouch for legitimate benefit requests
6. **Receive Support**: Approved requests are funded from the shared pool
7. **Democratic Governance**: Members vote on policy changes and benefit criteria

## Benefits Offered

- **Sick Leave Payments**: Income replacement when unable to work due to illness
- **Equipment Replacement**: Funding for essential tools and equipment (vehicle repairs, phones, etc.)
- **Emergency Financial Assistance**: Support during unexpected hardships
- **Safety Net**: Peace of mind knowing support is available when needed

## Smart Contract Architecture

This project uses Clarity smart contracts on the Stacks blockchain:

- `worker-contribution-tracker.clar`: Manages contributions, member profiles, and eligibility
- `mutual-aid-distribution.clar`: Handles benefit requests, verification, and payouts

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd gig-economy-benefits-pool

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Testing

```bash
# Run tests
npm test
```

## Contributing

We welcome contributions from the community! This is a mutual aid project built for gig workers, by gig workers.

## License

Open source - details TBD

## Support

For questions or support, please open an issue in the repository.

---

**Built to empower independent workers with the security they deserve.**
