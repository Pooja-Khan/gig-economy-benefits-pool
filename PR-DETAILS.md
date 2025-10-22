# Worker Benefits System Contracts

## Overview

This PR adds two smart contracts that form a mutual aid system for gig workers, enabling automatic contributions and democratic benefit distribution.

## Changes

### New Contracts

#### 1. Worker Contribution Tracker (`worker-contribution-tracker.clar`)

A 292-line contract managing the contribution side of the mutual aid pool.

**Key Features:**
- Member registration with customizable contribution rates (1-10% of earnings)
- Support for 4 work categories: rideshare, delivery, freelance, and other
- Automatic tracking of contributions from multiple gig platforms
- Risk-based multipliers for different work categories
- Contribution history and eligibility scoring
- Platform integration tracking

**Main Functions:**
- `register-member`: Join the pool with chosen work category and contribution rate
- `record-contribution`: Log contributions from gig job payments
- `update-contribution-rate`: Adjust personal contribution percentage
- `update-work-category`: Change work classification
- `calculate-eligibility-score`: Determine benefit eligibility based on participation

**Data Storage:**
- Member profiles with contribution statistics
- Platform integration records
- Detailed contribution history per member
- Category-based risk adjustments

#### 2. Mutual Aid Distribution (`mutual-aid-distribution.clar`)

A 386-line contract handling the distribution and governance of benefits.

**Key Features:**
- Three benefit types: sick leave, equipment replacement, emergency support
- Community-based vouching system for request verification
- Transparent approval/denial process with appeals
- Cooldown periods prevent benefit abuse
- Configurable rules per benefit type

**Main Functions:**
- `submit-benefit-request`: Request financial assistance with detailed reason
- `vouch-for-request`: Community members verify legitimate requests
- `approve-request` / `deny-request`: Admin decisions based on vouches
- `distribute-benefit`: Execute approved payouts
- `submit-appeal`: Challenge denied requests with additional context

**Benefit Rules:**
- Sick Leave: Up to 5,000 STX, requires 3 vouches, 30-day cooldown
- Equipment: Up to 3,000 STX, requires 2 vouches, 60-day cooldown
- Emergency: Up to 2,000 STX, requires 4 vouches, 15-day cooldown

**Fraud Prevention:**
- Members cannot vouch for their own requests
- Each member can only vouch once per request
- Minimum vouch thresholds must be met
- Contribution history factors into eligibility
- Appeals process for transparency

## Architecture

The contracts are designed as independent modules without cross-contract calls:

- **Contribution Tracker** focuses on the inflow: registering workers, tracking payments, and calculating eligibility
- **Distribution** focuses on the outflow: processing requests, community verification, and distributing funds

Both maintain their own state and can be deployed independently while working together as part of the broader system.

## Technical Details

- **Language**: Clarity
- **Total Lines**: 678 (292 + 386)
- **Error Handling**: Comprehensive error codes for all failure cases
- **Data Structures**: Efficient use of maps for member data, requests, and history
- **Admin Controls**: Owner-only functions for platform registration and rule updates

## Testing

Both contracts pass `clarinet check` with only standard warnings about unchecked data (which is intentional for flexible string inputs).

## Benefits to Gig Workers

1. **Safety Net**: Access to funds during emergencies, illness, or equipment failures
2. **Democratic Control**: Community decides benefit criteria through vouching
3. **Transparency**: All rules, limits, and distributions are on-chain
4. **Flexibility**: Workers choose their contribution level and work category
5. **Fair Access**: Eligibility based on participation, not arbitrary criteria
6. **Multi-Platform**: Works across rideshare, delivery, freelance platforms

## Next Steps

- Add integration tests for key workflows
- Document API endpoints for platform integrations
- Create governance proposal system for rule changes
- Build frontend for member registration and benefit requests
