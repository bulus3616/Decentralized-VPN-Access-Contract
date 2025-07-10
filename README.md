# 🔐 Decentralized VPN Access Contract

A trustless smart contract enabling users to pay for temporary encrypted access to VPN nodes without central intermediaries.

## 🚀 Features

- **🌐 Node Registration**: VPN operators can register their nodes and set pricing
- **💰 Pay-per-Use**: Users pay only for the access time they need
- **⏰ Time-based Access**: Access expires automatically after purchased duration
- **🔑 Cryptographic Keys**: Secure access keys generated for each session
- **⭐ Reputation System**: Rate nodes to build trust in the network
- **💸 Automatic Payouts**: Node operators can withdraw earnings anytime

## 📋 Usage Instructions

### For VPN Node Operators 🖥️

1. **Register Your Node**
   ```clarity
   (contract-call? .decentralized-vpn-access register-node "your-endpoint.com:8080" u1000)
   ```

2. **Update Node Status**
   ```clarity
   (contract-call? .decentralized-vpn-access update-node-status true)
   ```

3. **Withdraw Earnings**
   ```clarity
   (contract-call? .decentralized-vpn-access withdraw-earnings)
   ```

### For Users 👤

1. **Purchase Access**
   ```clarity
   (contract-call? .decentralized-vpn-access purchase-access 'SP1A2B3C4D5E6F7G8H9I0J1K2L3M4N5O6P7Q8R9S0T u100)
   ```

2. **Check Access Status**
   ```clarity
   (contract-call? .decentralized-vpn-access check-access-validity tx-sender 'SP1A2B3C4D5E6F7G8H9I0J1K2L3M4N5O6P7Q8R9S0T)
   ```

3. **Rate a Node**
   ```clarity
   (contract-call? .decentralized-vpn-access rate-node 'SP1A2B3C4D5E6F7G8H9I0J1K2L3M4N5O6P7Q8R9S0T u85)
   ```

## 🔍 Read-Only Functions

- `get-node-info`: Get node details and statistics
- `get-user-access`: Check user's access information
- `get-node-earnings`: View pending earnings for a node
- `get-contract-settings`: View contract configuration
- `check-access-validity`: Verify if access is still valid

## ⚙️ Configuration

- **Minimum Access Fee**: 1,000,000 µSTX (configurable by owner)
- **Maximum Access Duration**: 144 blocks (~24 hours, configurable by owner)
- **Reputation Scale**: 1-100 (50 starting reputation for new nodes)

## 🏗️ Contract Architecture

The contract uses three main data structures:

1. **vpn-nodes**: Node registration and metadata
2. **user-access**: Active user access sessions
3. **node-earnings**: Pending withdrawal amounts

## 🛡️ Security Features

- ✅ Access expiration enforcement
- ✅ Minimum fee requirements
- ✅ Owner-only administrative functions
- ✅ Reputation-based trust system
- ✅ Secure access key generation

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 📊 Economic Model

- Node operators set their own pricing per block
- Users pay upfront for access duration
- Earnings are held in contract until withdrawal
- Reputation affects node visibility and trust

## 🔧 Development

Built with [Clarinet](https://github.com/hirosystems/clarinet) for Stacks blockchain development.

## 📄 License

MIT License - feel free to use and modify as needed.
