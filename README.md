
A blockchain-based system for managing pet adoptions, ownership transfers, and vaccination responsibilities on the Stacks blockchain using Clarity smart contracts.

## Overview

This smart contract provides a transparent and immutable system for tracking pet ownership, adoption histories, vaccination records, and care obligations. Animal shelters, veterinary clinics, and pet owners can use this platform to ensure accountability and proper care standards.

## Core Features

### Pet Registration
- Register pets with unique identifiers
- Store breed, age, species, and health status
- Link pets to current owners or shelters
- Track registration timestamps

### Adoption Management
- Transfer ownership from shelters to adopters
- Record adoption dates and terms
- Maintain complete adoption history
- Verify adopter eligibility

### Vaccination Tracking
- Log vaccination records with dates and types
- Set vaccination due dates and reminders
- Track compliance with vaccination schedules
- Monitor overdue vaccinations

### Care Obligations
- Define mandatory care requirements
- Track completion of care milestones
- Record veterinary visits and checkups
- Monitor compliance status

### Ownership Verification
- Verify current ownership status
- View ownership history
- Validate transfer authenticity
- Check owner credentials

## Contract Functions

### Public Functions
- `register-pet`: Register a new pet in the system
- `transfer-ownership`: Transfer pet ownership between parties
- `log-vaccination`: Record vaccination administration
- `update-vaccination-due`: Set next vaccination due date
- `record-care-milestone`: Log care obligation completion
- `update-pet-status`: Modify pet health or availability status
- `set-adoption-fee`: Define adoption fees for shelter pets
- `complete-adoption`: Finalize adoption process
- `report-lost-pet`: Mark pet as lost
- `report-found-pet`: Mark lost pet as found

### Read-Only Functions
- `get-pet-details`: Retrieve comprehensive pet information
- `get-owner-info`: Get current owner details
- `get-vaccination-history`: View all vaccination records
- `check-vaccination-status`: Verify vaccination compliance
- `get-adoption-history`: View complete adoption timeline
- `get-care-obligations`: List all pending care requirements
- `verify-ownership`: Confirm ownership status
- `get-overdue-vaccinations`: List pets with overdue vaccines

## Data Structures

### Pet Record
- Pet ID (unique identifier)
- Name, species, breed
- Birth date and age
- Current owner address
- Registration date
- Health status
- Microchip number
- Current location

### Vaccination Record
- Vaccination ID
- Pet ID reference
- Vaccine type
- Administration date
- Due date for next dose
- Veterinarian address
- Batch number

### Adoption Record
- Adoption ID
- Pet ID reference
- Previous owner
- New owner
- Adoption date
- Adoption fee
- Terms and conditions hash

### Care Obligation
- Obligation ID
- Pet ID reference
- Obligation type
- Due date
- Completion status
- Completion date
- Notes

## Usage Examples

### Registering a Pet
Shelters or owners register pets with all relevant details including species, breed, birth date, and health information.

### Processing an Adoption
When someone adopts a pet, the system transfers ownership, records the adoption terms, sets up vaccination schedules, and establishes care obligations.

### Logging Vaccinations
Veterinarians or owners log each vaccination, automatically updating the pet's health records and setting next due dates.

### Tracking Care Compliance
The system monitors whether owners complete required care milestones like annual checkups, grooming, or training.

## Security Features

- Only authorized parties can register pets
- Ownership transfers require both parties' validation
- Vaccination records can only be added by verified sources
- Immutable history prevents tampering
- Access controls for sensitive operations

## Installation

1. Install Clarinet CLI
2. Clone this repository
3. Navigate to project directory
4. Run `clarinet check` to verify contract syntax
5. Deploy to testnet or mainnet

## Testing

Run the test suite with:
```bash
clarinet test
```

## Configuration

See `Clarinet.toml` for contract configuration and deployment settings.

## License

MIT License

## Support

For issues, questions, or contributions, please open an issue in the repository.
