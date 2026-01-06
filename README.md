
A decentralized blockchain system for recording, verifying, and publicly sharing water quality test results. This smart contract provides communities with an immutable, transparent platform to document water safety data, enabling citizens to track water quality trends over time and hold authorities accountable.

## Overview

The Water Quality Registry contract allows authorized testing facilities and community monitors to submit comprehensive water quality reports that are permanently recorded on the blockchain. Each report includes detailed measurements of key water quality indicators, location data, and tester credentials.

## Core Features

### Water Quality Report Submission
- Record comprehensive test results including pH, turbidity, dissolved oxygen, contaminant levels
- Attach GPS coordinates and location descriptions
- Link reports to specific water sources (rivers, wells, treatment plants)
- Include timestamp and testing authority information

### Public Access & Transparency
- Anyone can query reports by location, date range, or water source
- View complete testing history for any monitored location
- Track water quality trends over time
- Verify testing authority credentials

### Authority Management
- Contract owner can authorize testing facilities and monitors
- Revoke authorization for compromised or fraudulent testers
- Maintain a registry of certified water testing authorities
- Track total reports submitted by each authority

### Data Integrity
- All reports are immutable once recorded
- Sequential report numbering prevents manipulation
- Cryptographic verification of testing authority
- Transparent audit trail for accountability

## Technical Specifications

### Data Structures

**Water Quality Report**
- Report ID (unique identifier)
- Water source identifier
- Location coordinates (latitude/longitude)
- Collection timestamp
- pH level
- Turbidity (NTU)
- Dissolved oxygen (mg/L)
- Total dissolved solids (mg/L)
- Contaminant levels (heavy metals, bacteria, chemicals)
- Testing authority principal
- Additional notes

**Testing Authority**
- Principal address
- Authorization status
- Registration date
- Total reports submitted
- Authority name/identifier

### Key Functions

**Administrative**
- `initialize-contract`: Set up contract with deployer as owner
- `authorize-testing-authority`: Grant testing privileges
- `revoke-testing-authority`: Remove testing privileges
- `update-contract-owner`: Transfer ownership

**Report Management**
- `submit-water-report`: Record new water quality test results
- `submit-urgent-alert`: Flag critical contamination events
- `add-followup-test`: Link related test results

**Query Functions**
- `get-report-by-id`: Retrieve specific report details
- `get-reports-by-location`: Find all tests for a water source
- `get-reports-by-authority`: View tests from specific tester
- `get-authority-info`: Check authorization status
- `get-location-report-count`: Count tests for an area
- `verify-safe-levels`: Check if measurements meet standards

## Use Cases

### Community Water Monitoring
Local volunteers can document water quality in their neighborhoods, creating a comprehensive dataset that reveals patterns and potential hazards.

### Municipal Accountability
Cities must publish treatment plant test results, allowing citizens to verify claims about water safety and detect issues early.

### Environmental Protection
Track pollution events and their long-term impact on water sources, providing evidence for enforcement actions.

### Public Health Response
Quickly identify contamination incidents and alert affected communities before widespread exposure occurs.

### Research & Analysis
Scientists and policymakers can access historical water quality data to study trends, evaluate interventions, and develop better standards.

## Safety Standards

The contract includes programmable thresholds for water quality parameters:
- pH: 6.5 - 8.5 (safe drinking water range)
- Turbidity: < 5 NTU
- Dissolved Oxygen: > 6 mg/L
- Total Dissolved Solids: < 500 mg/L
- Bacterial contamination: 0 CFU/100ml

Reports automatically flag values outside safe ranges for immediate attention.

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for contract deployment

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
```bash
clarinet deploy
```

### Submitting Your First Report
1. Get authorized by contract owner
2. Collect water sample and perform laboratory analysis
3. Call `submit-water-report` with complete test data
4. Report is permanently recorded and publicly accessible

## Data Privacy

While all reports are public, the system protects privacy by:
- Using pseudonymous principal addresses
- Allowing approximate location reporting
- Not requiring personal information from testers

## Future Enhancements

- Integration with IoT sensors for automated reporting
- Multi-signature verification for sensitive locations
- Reward mechanisms for consistent community monitoring
- Cross-chain data sharing with environmental databases
- Mobile app integration for field testing

## License

MIT License

## Contact

For questions about implementation or deployment, please open an issue in this repository.
