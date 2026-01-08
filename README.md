[![Clarity](https://img.shields.io/badge/Clarity-Smart%20Contract-green)](https://clarity-lang.org/)
[![Stacks](https://img.shields.io/badge/Stacks-Blockchain-blue)](https://www.stacks.co/)

BillChain is a comprehensive blockchain-based smart contract system for managing utility bills and payments in a decentralized manner. Built on the Stacks blockchain using Clarity smart contract language, it provides a transparent, secure, and automated solution for utility payment management.

## 🌟 Features

### Core Functionality
- **Multi-Utility Support**: Electricity, Water, Gas, Internet, Phone, and Waste Management
- **Provider Registration**: Utility companies can register and manage their services
- **Customer Management**: Secure customer registration and profile management
- **Bill Issuance**: Automated bill generation with customizable billing periods
- **Payment Processing**: Secure payment handling with late fee calculations
- **Payment Tracking**: Complete payment history and statistics

### Advanced Features
- **Late Fee Calculation**: Automatic 5% daily late fee for overdue bills
- **Real-time Statistics**: Track total bills, payments, and revenue
- **Bill Status Monitoring**: Check payment status and overdue bills
- **Administrative Controls**: Contract owner can manage providers and customers
- **Audit Trail**: Complete transaction history with blockchain immutability

## 🏗️ Smart Contract Architecture

### Data Structures

#### Utility Providers
```clarity
{
  name: (string-ascii 50),
  utility-type: uint,
  contact-info: (string-ascii 100),
  rate-per-unit: uint,
  is-active: bool,
  total-bills-issued: uint,
  total-revenue-collected: uint
}
```

#### Customers
```clarity
{
  address: principal,
  name: (string-ascii 50),
  contact-info: (string-ascii 100),
  total-bills: uint,
  total-paid: uint,
  registration-block: uint,
  is-active: bool
}
```

#### Bills
```clarity
{
  provider-id: uint,
  customer-id: uint,
  utility-type: uint,
  amount-due: uint,
  units-consumed: uint,
  issue-date: uint,
  due-date: uint,
  is-paid: bool,
  payment-date: (optional uint),
  payment-amount: uint,
  late-fee: uint,
  bill-period: (string-ascii 20)
}
```

## 🚀 Getting Started

### Prerequisites
- [Clarinet CLI](https://docs.hiro.so/clarinet/installation)
- Node.js and npm (for testing)
- Stacks wallet for interaction

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd BillChain
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Check contract syntax**
   ```bash
   clarinet check
   ```

4. **Run tests**
   ```bash
   npm test
   ```

## 💡 Usage

### For Utility Providers

1. **Register as a Provider**
   ```clarity
   (contract-call? .bill-chain register-provider 
     "Electric Company" 
     u1  ;; ELECTRICITY
     "contact@electric.com"
     u50) ;; 50 units per STX
   ```

2. **Issue Bills**
   ```clarity
   (contract-call? .bill-chain issue-bill
     u1          ;; provider-id
     u1          ;; customer-id
     u100        ;; units-consumed
     u1000       ;; due-date (block height)
     "2024-01")  ;; bill-period
   ```

### For Customers

1. **Register as Customer**
   ```clarity
   (contract-call? .bill-chain register-customer
     "John Doe"
     "john@email.com")
   ```

2. **Pay Bills**
   ```clarity
   (contract-call? .bill-chain pay-bill
     u1    ;; bill-id
     u5000) ;; payment-amount
   ```

### For Administrators

1. **Deactivate Provider**
   ```clarity
   (contract-call? .bill-chain deactivate-provider u1)
   ```

2. **Deactivate Customer**
   ```clarity
   (contract-call? .bill-chain deactivate-customer u1)
   ```

## 🔍 Contract Functions

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `register-provider` | Register new utility provider | name, utility-type, contact-info, rate-per-unit |
| `register-customer` | Register new customer | name, contact-info |
| `issue-bill` | Create new bill | provider-id, customer-id, units-consumed, due-date, bill-period |
| `pay-bill` | Pay existing bill | bill-id, payment-amount |
| `deactivate-provider` | Deactivate provider (admin only) | provider-id |
| `deactivate-customer` | Deactivate customer (admin only) | customer-id |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-bill` | Get bill details | Bill data or none |
| `get-customer` | Get customer details | Customer data or none |
| `get-provider` | Get provider details | Provider data or none |
| `get-customer-id-by-principal` | Get customer ID from address | Customer ID or none |
| `get-contract-stats` | Get contract statistics | Statistics object |
| `is-bill-overdue` | Check if bill is overdue | Boolean |
| `get-customer-unpaid-bills` | Get unpaid bills count | Number or error |
| `get-provider-revenue` | Get provider's total revenue | Amount or error |

## 🏷️ Utility Types

| Constant | Value | Description |
|----------|-------|-------------|
| `ELECTRICITY` | u1 | Electrical utility services |
| `WATER` | u2 | Water utility services |
| `GAS` | u3 | Gas utility services |
| `INTERNET` | u4 | Internet service provider |
| `PHONE` | u5 | Telephone services |
| `WASTE_MANAGEMENT` | u6 | Waste disposal services |

## ⚠️ Error Codes

| Error | Code | Description |
|-------|------|-------------|
| `ERR_NOT_AUTHORIZED` | u100 | User not authorized for action |
| `ERR_BILL_NOT_FOUND` | u101 | Bill does not exist |
| `ERR_INSUFFICIENT_PAYMENT` | u102 | Payment amount too low |
| `ERR_BILL_ALREADY_PAID` | u103 | Bill already marked as paid |
| `ERR_INVALID_AMOUNT` | u104 | Invalid amount provided |
| `ERR_INVALID_DUE_DATE` | u105 | Invalid due date |
| `ERR_UTILITY_PROVIDER_NOT_FOUND` | u106 | Provider does not exist |
| `ERR_CUSTOMER_NOT_FOUND` | u107 | Customer does not exist |
| `ERR_PAYMENT_FAILED` | u108 | Payment processing failed |
| `ERR_INVALID_UTILITY_TYPE` | u109 | Invalid utility type |
| `ERR_BILL_OVERDUE` | u110 | Bill is overdue |

## 🧪 Testing

Run the test suite to ensure contract functionality:

```bash
# Install dependencies
npm install

# Run all tests
npm test

# Run specific test file
npm test -- tests/bill-chain.test.ts
```

## 📁 Project Structure

```
BillChain/
├── contracts/
│   └── bill-chain.clar          # Main smart contract
├── tests/
│   └── bill-chain.test.ts       # Test suite
├── settings/
│   ├── Devnet.toml              # Development network settings
│   ├── Testnet.toml             # Test network settings
│   └── Mainnet.toml             # Main network settings
├── docs/                        # Documentation
├── Clarinet.toml                # Clarinet configuration
├── package.json                 # Node.js dependencies
└── README.md                    # This file
```

## 🔒 Security Features

- **Access Control**: Owner-only administrative functions
- **Input Validation**: Comprehensive parameter validation
- **State Consistency**: Atomic operations ensure data integrity
- **Overflow Protection**: Safe arithmetic operations
- **Authorization Checks**: User permission validation

## 🚀 Deployment

### Development Network
```bash
clarinet console
```

### Testnet Deployment
1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet or Stacks CLI

### Mainnet Deployment
1. Configure mainnet settings in `settings/Mainnet.toml`
2. Deploy through official Stacks deployment tools

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🔗 Links

- [Stacks Blockchain](https://www.stacks.co/)
- [Clarity Language](https://clarity-lang.org/)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Stacks.js Documentation](https://docs.hiro.so/stacks.js)

## 📞 Support

For support and questions:
- Open an issue on GitHub
- Join the Stacks community Discord
- Check the official Stacks documentation

---

**BillChain** - Revolutionizing utility payments through blockchain technology 🚀