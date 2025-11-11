# Transit Paratransit No-Show Management

## Overview

The Transit Paratransit No-Show Management system is an accessible transportation platform built on the Stacks blockchain that tracks missed trips, implements progressive penalties, and optimizes service reliability for paratransit operations. This smart contract system ensures fair usage policies while maintaining compliance with ADA requirements.

## Purpose

Paratransit services provide essential transportation for individuals with disabilities. No-show management is critical for:

- **Accountability**: Track missed appointments without advance cancellation
- **Progressive Penalties**: Implement fair and documented penalty policies
- **Service Optimization**: Improve resource allocation and scheduling reliability
- **Pattern Analysis**: Identify trends and potential system improvements
- **ADA Compliance**: Balance enforcement with necessary service protections

## Key Features

### Rider Management
- Rider registration and profile management
- Account status tracking (active, warning, suspended)
- Accommodation and disability documentation
- Eligibility verification
- Principal-based account ownership

### No-Show Tracking
- Automated no-show incident recording
- Timestamp and trip documentation
- Cancellation window enforcement (typically 2-hour minimum)
- Excuse tracking and appeal management
- Contextual pattern analysis

### Progressive Penalty System
- Tiered warning structure
- Automatic status escalation
- Suspension period management
- Grace period after warnings
- Reset mechanisms after compliance periods

### Suspension Management
- Automated suspension triggers based on policy
- Defined suspension durations
- Appeal and reinstatement processes
- Service restoration workflows
- Compliance tracking

### Pattern Analysis
- No-show rate calculations
- Trend identification over time periods
- Route-specific patterns
- Time-of-day analysis
- Seasonal variation tracking

## Smart Contract Architecture

### Core Contract: `no-show-manager`

This contract implements complete no-show lifecycle management:

**Data Structures:**
- Rider profiles with status and history
- No-show incident records
- Warning and suspension logs
- Appeal records
- Service utilization metrics

**Key Functions:**
- `register-rider`: Onboard new paratransit users
- `record-no-show`: Document missed trip incidents
- `record-excuse`: Log valid reasons for missed trips
- `issue-warning`: Generate penalty warnings
- `suspend-rider`: Implement account suspension
- `appeal-penalty`: Request review of penalties
- `reinstate-rider`: Restore suspended accounts
- `calculate-rate`: Compute no-show percentages

## Technical Specifications

**Blockchain:** Stacks  
**Smart Contract Language:** Clarity  
**Access Control:** Role-based (Transit Authority, Schedulers, Riders)  
**Compliance:** ADA service requirements

## Use Cases

1. **Transit Agencies**: Manage paratransit no-show policies across service area
2. **ADA Compliance Officers**: Ensure fair and documented penalty procedures
3. **Scheduling Operations**: Optimize vehicle and driver allocation
4. **Quality Assurance Teams**: Track service reliability metrics
5. **Customer Service**: Manage appeals and reinstatements transparently

## Benefits

- **Fair Enforcement**: Transparent, blockchain-based penalty tracking
- **Improved Reliability**: Reduced no-shows improve service for all riders
- **Resource Optimization**: Better scheduling based on reliable ridership
- **ADA Compliance**: Documented processes with appeal rights
- **Data-Driven Decisions**: Pattern analysis for service improvements
- **Transparency**: Immutable record of all incidents and penalties

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment
- Node.js for testing

### Installation

```bash
# Clone the repository
git clone https://github.com/olaniyid969/Transit-paratransit-no-show-management.git

# Navigate to project
cd Transit-paratransit-no-show-management

# Install dependencies
npm install

# Run tests
clarinet test

# Check contract syntax
clarinet check
```

### Development Workflow

1. **Main Branch**: Project initialization and documentation
2. **Development Branch**: Smart contract implementations
3. **Testing**: Comprehensive coverage for all functions

## Project Structure

```
Transit-paratransit-no-show-management/
├── contracts/
│   └── no-show-manager.clar
├── tests/
│   └── no-show-manager_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Penalty Policy Framework

### Typical Policy Structure
1. **First Incident**: Warning letter
2. **Second Incident (30 days)**: Second warning
3. **Third Incident (30 days)**: 7-day suspension
4. **Fourth Incident (60 days)**: 14-day suspension
5. **Fifth Incident (60 days)**: 30-day suspension

### Valid Excuses
- Medical emergencies
- Family emergencies
- Agency operational issues (late pickup, vehicle breakdown)
- Natural disasters or severe weather
- Provider-initiated cancellation within 2-hour window

## ADA Compliance Considerations

- **Appeal Rights**: All riders can appeal penalties
- **Accommodation**: System tracks disability-related considerations
- **Documentation**: All decisions recorded with justification
- **Reinstatement**: Clear process for service restoration
- **Non-Discrimination**: Penalties applied consistently per policy

## Security Considerations

- **Access Control**: Only authorized transit staff can record incidents
- **Data Privacy**: Sensitive rider information protected
- **Audit Trail**: All actions permanently recorded on blockchain
- **Appeal Process**: Fair review mechanism for disputed incidents

## Performance Metrics

The system tracks:
- Total no-shows per rider
- No-show rate (percentage of scheduled trips)
- Time since last incident
- Active warning/suspension status
- Service utilization patterns

## Future Enhancements

- Integration with scheduling systems
- Automated notification system
- Mobile app for rider self-service
- Predictive analytics for no-show likelihood
- Multi-agency coordination features
- Real-time status dashboards

## Contributing

Contributions welcome! Please follow standard fork-and-pull request workflow.

## License

MIT License - See LICENSE file for details

## Support

For questions or support, please open an issue in the GitHub repository.

## Acknowledgments

Built with Clarinet and Clarity for the Stacks blockchain ecosystem, supporting accessible transportation services.
