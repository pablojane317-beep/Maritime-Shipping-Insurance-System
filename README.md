# Maritime Shipping Insurance System

## Overview

The Maritime Shipping Insurance System is a parametric marine insurance platform built on the Stacks blockchain using Clarity smart contracts. This platform leverages real-time vessel tracking, weather data, and port information to provide automated cargo and vessel insurance claims processing based on objective, verifiable parameters.

## System Architecture

### Core Components

The system consists of three main smart contracts that work together to provide comprehensive maritime insurance coverage:

#### 1. Vessel Tracking Oracle (`vessel-tracking-oracle`)
- **Purpose**: AIS (Automatic Identification System) data integration for real-time vessel location and route deviation detection
- **Features**:
  - Real-time vessel position monitoring
  - Route deviation detection and alerts
  - Speed and course tracking
  - Port arrival/departure notifications
  - Integration with maritime tracking services

#### 2. Weather Maritime Oracle (`weather-maritime-oracle`)
- **Purpose**: Maritime weather data oracle for storm and rough sea condition triggers
- **Features**:
  - Real-time weather condition monitoring
  - Storm detection and severity assessment
  - Sea state and wave height tracking
  - Weather-related risk assessment
  - Integration with marine weather services

#### 3. Port Delay Processor (`port-delay-processor`)
- **Purpose**: Automated claim processing for port delays and cargo damage based on parametric triggers
- **Features**:
  - Port congestion monitoring
  - Delay duration calculation
  - Automated claim triggers
  - Cargo damage assessment based on delay duration
  - Integration with port authority systems

## Key Features

### Parametric Insurance Model
- **Objective Triggers**: Claims are automatically triggered based on predefined, measurable parameters
- **Reduced Processing Time**: No need for manual claim assessment in many cases
- **Transparent Conditions**: All policy conditions are encoded in smart contracts
- **Immutable Records**: All data and decisions are recorded on the blockchain

### Real-Time Data Integration
- **AIS Data**: Direct integration with vessel tracking systems
- **Weather APIs**: Connection to maritime weather services
- **Port Systems**: Integration with port authority databases
- **IoT Sensors**: Support for onboard vessel sensors

### Automated Claim Processing
- **Instant Payouts**: Automatic claim processing when trigger conditions are met
- **Reduced Fraud**: Objective data sources minimize fraudulent claims
- **Lower Costs**: Reduced administrative overhead
- **24/7 Monitoring**: Continuous monitoring of insured vessels and cargo

## Use Cases

### Cargo Insurance
- **Delay Coverage**: Compensation for cargo delays due to weather or port congestion
- **Route Deviation**: Coverage for unexpected route changes
- **Condition Monitoring**: Protection against cargo damage due to environmental factors

### Vessel Insurance
- **Weather Damage**: Automatic claims for storm-related vessel damage
- **Port Delays**: Compensation for extended port stays
- **Route Efficiency**: Incentives for optimal routing

### Supply Chain Protection
- **End-to-End Visibility**: Complete tracking from origin to destination
- **Risk Mitigation**: Proactive risk identification and management
- **Performance Metrics**: Data-driven insights for supply chain optimization

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Consensus**: Proof of Transfer (PoX)

### Data Sources
- **AIS Networks**: Global vessel tracking data
- **Weather Services**: Marine weather APIs
- **Port Authorities**: Official port delay and congestion data
- **Satellite Data**: Remote sensing for weather and vessel monitoring

### Integration APIs
- **RESTful APIs**: Standard HTTP interfaces for data ingestion
- **Webhook Support**: Real-time event notifications
- **GraphQL**: Flexible data querying capabilities

## Getting Started

### Prerequisites
- Clarinet CLI tool
- Node.js and npm
- Git

### Installation
```bash
git clone https://github.com/pablojane317-beep/Maritime-Shipping-Insurance-System.git
cd Maritime-Shipping-Insurance-System
npm install
```

### Development
```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Deploy to testnet
clarinet deploy --testnet
```

## Smart Contract Details

### Data Structures
- **Vessel Records**: Position, course, speed, destination
- **Weather Data**: Conditions, forecasts, alerts
- **Policy Information**: Coverage details, premiums, claims history
- **Claims**: Trigger events, processing status, payouts

### Functions
- **Policy Creation**: Create new insurance policies
- **Data Ingestion**: Receive and process external data
- **Claim Evaluation**: Assess trigger conditions
- **Payout Processing**: Execute automatic payments

### Security Features
- **Access Controls**: Role-based permissions for data updates
- **Data Validation**: Cryptographic verification of external data
- **Emergency Stops**: Circuit breakers for system protection
- **Audit Trails**: Complete transaction history

## Roadmap

### Phase 1 (Current)
- Core contract development
- Basic vessel tracking integration
- Simple weather monitoring
- Manual claim processing fallback

### Phase 2
- Advanced analytics and ML integration
- IoT sensor integration
- Mobile applications
- Enhanced user interfaces

### Phase 3
- Multi-chain deployment
- Global port integration
- AI-powered risk assessment
- Regulatory compliance tools

## Contributing

We welcome contributions to the Maritime Shipping Insurance System. Please see our contributing guidelines for more information.

### Development Process
1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Submit a pull request

### Code Standards
- Follow Clarity best practices
- Include comprehensive tests
- Document all functions
- Maintain security standards

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support, please contact our development team or open an issue in the GitHub repository.

## Disclaimer

This is experimental software. Please conduct thorough testing before using in production environments. Maritime insurance involves significant financial risk, and this platform should be thoroughly audited before handling real-world policies.