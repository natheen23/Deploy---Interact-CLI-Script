# 🚀 Deploy & Interact CLI Script

A comprehensive Clarity smart contract designed to teach **deployment automation** and **CLI interaction** using Clarinet. This project demonstrates how to deploy contracts and interact with them programmatically through command-line interfaces.

## 📋 Contract Overview

This smart contract implements a **user management system** with balance tracking, transaction history, and administrative controls. It's perfect for learning how to:

- 🔧 Deploy contracts using Clarinet CLI
- 💻 Interact with deployed contracts via command line
- 📊 Query contract state and user data
- 🔄 Perform automated contract operations

## ✨ Features

- **👤 User Registration**: Register users in the system
- **💰 Balance Management**: Deposit and withdraw funds
- **🔄 Transfers**: Send funds between registered users
- **📈 Statistics Tracking**: Monitor contract usage and transactions
- **🛡️ Admin Controls**: Owner-only functions for contract management
- **📊 Read-Only Queries**: Retrieve user info, balances, and contract stats

## 🛠️ Setup & Deployment

### Prerequisites
- Clarinet installed on your system
- Basic understanding of Stacks blockchain

### Deploy the Contract

```bash
clarinet deploy --testnet
```

### Initialize the Contract

```bash
clarinet call initialize-contract '"MyDemoContract"' --testnet
```

## 🎯 CLI Interaction Examples

### Register a New User

```bash
clarinet call register-user --testnet
```

### Make a Deposit

```bash
clarinet call deposit 1000 --testnet
```

### Withdraw Funds

```bash
clarinet call withdraw 500 --testnet
```

### Transfer to Another User

```bash
clarinet call transfer 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM 250 --testnet
```

### Check User Balance

```bash
clarinet call get-user-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM --testnet
```

### View Contract Statistics

```bash
clarinet call get-contract-stats --testnet
```

### Get Contract Information

```bash
clarinet call get-contract-info --testnet
```

## 📚 Learning Objectives

This project teaches you:

1. **🔧 Contract Deployment**: How to deploy Clarity contracts using Clarinet
2. **💻 CLI Automation**: Scripting contract interactions for automation
3. **📊 State Management**: Reading and writing contract state
4. **🔍 Data Queries**: Efficiently querying contract data
5. **🛡️ Access Control**: Implementing owner-only functions
6. **📈 Event Tracking**: Monitoring contract usage and statistics

## 🎮 Available Functions

### Public Functions
- `initialize-contract` - Set up the contract with a name
- `register-user` - Register a new user
- `deposit` - Add funds to user balance
- `withdraw` - Remove funds from user balance
- `transfer` - Send funds between users
- `update-user-status` - Admin function to update user status
- `toggle-contract-status` - Admin function to enable/disable contract

### Read-Only Functions
- `get-user-info` - Get complete user information
- `get-user-balance` - Get user's current balance
- `get-contract-info` - Get contract metadata
- `get-contract-stats` - Get usage statistics
- `get-transaction` - Get specific transaction details
- `is-user-registered` - Check if user is registered

## 🔧 Automation Scripts

Create shell scripts to automate common operations:

### deploy-and-setup.sh
```bash
#!/bin/bash
clarinet deploy --testnet
clarinet call initialize-contract '"AutomatedContract"' --testnet
echo "✅ Contract deployed and initialized!"
```

### bulk-operations.sh
```bash
#!/bin/bash
clarinet call register-user --testnet
clarinet call deposit 1000 --testnet
clarinet call get-user-balance $USER_ADDRESS --testnet
echo "✅ Bulk operations completed!"
```

## 🎯 Next Steps

1. **🔄 Extend Functionality**: Add more complex business logic
2. **🧪 Write Tests**: Create comprehensive test suites
3. **📱 Build Frontend**: Create a web interface for the contract
4. **🔗 Integration**: Connect with other Stacks ecosystem tools
5. **📊 Analytics**: Add more detailed reporting and analytics

## 🤝 Contributing

Feel free to fork this project and experiment with different CLI automation patterns. This is a learning-focused project designed to help you master Clarinet and contract deployment workflows!

---

**Happy Coding!** 🎉 Use this project as a foundation for building more complex automated deployment and interaction systems.
```

**Git Commit Message:**
```
feat: implement CLI automation demo contract with user management and deployment scripts
```

**GitHub Pull Request Title:**
```
🚀 Add Deploy & Interact CLI Script - Clarinet Automation Demo
```

**GitHub Pull Request Description:**
```
## 📋 Summary
Added a comprehensive Clarity smart contract designed to teach deployment automation and CLI interaction using Clarinet.

## ✨ What's Added
- **Smart Contract**: Complete user management system with balance tracking
- **CLI Examples**: Comprehensive command-line interaction examples
- **Documentation**: Detailed README with setup and usage instructions
- **Learning Focus**: Automation and deployment basics for Stacks developers

## 🎯 Features Implemented
- User registration and management
- Balance deposits and withdrawals
- Inter-user transfers
- Transaction history tracking
- Administrative controls
- Comprehensive read-only queries
- Contract statistics and monitoring

## 🛠️ Technical Details
- 150+ lines of clean Clarity code
- Error handling with custom error codes

