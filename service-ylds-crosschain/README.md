# YLDS Cross-Chain Event Parser Service

A comprehensive Go service for parsing and monitoring YLDS (Yield Stablecoin) events on the Sui blockchain.

## 🚀 Features

- **Real-time Event Monitoring** - WebSocket-based live event streaming
- **Comprehensive Event Types** - Mint, Burn, Transfer, Compliance, Admin events
- **RESTful API** - Query events and statistics
- **Web Dashboard** - Real-time web interface for monitoring
- **Configurable Filtering** - Enable/disable specific event types
- **Local Development Support** - Easy setup for local Sui fullnode

## 📋 Event Types Tracked

### Mint Events
- Receipt-based minting from cross-chain deposits
- Asset, chain, and transaction hash tracking
- Amount and recipient information

### Burn Events  
- Token burning with supply reduction
- Burner address and amount tracking

### Transfer Events
- Token transfers between addresses
- Amount and participant tracking

### Compliance Events
- Allow list additions/removals
- KYC verification status changes
- Officer role management

### Admin Events
- System configuration changes
- Emergency operations
- Role transfers

## 🔧 Setup

### Prerequisites
- Go 1.21+
- Sui CLI installed
- Local Sui fullnode running (for local development)

### Quick Start

1. **Clone and Setup**
```bash
cd /Users/arnabmitra/my_stablecoin/service-ylds-crosschain
chmod +x setup_local.sh
./setup_local.sh
```

2. **Install Dependencies**
```bash
go mod tidy
```

3. **Configure Environment**
```bash
cp .env.example .env
# Edit .env with your configuration
```

4. **Run Service**
```bash
go run main.go imports.go
```

5. **Access Web Interface**
Open http://localhost:8080 in your browser

## 📡 API Endpoints

### Health Check
```bash
GET /health
```
Returns service status and basic information.

### Get All Events
```bash
GET /events?limit=50
```
Returns recent events with optional limit parameter.

### Get Events by Type
```bash
GET /events/mint      # Mint events only
GET /events/burn      # Burn events only
GET /events/transfer  # Transfer events only
GET /events/compliance # Compliance events only
```

### Statistics
```bash
GET /stats
```
Returns aggregated statistics including total minted, burned, and current supply.

### WebSocket Live Feed
```bash
WS /ws
```
Real-time event streaming via WebSocket.

## 🛠️ Local Commands

The setup script creates convenient command scripts:

### Mint YLDS
```bash
./mint_ylds.sh [amount] [recipient]
```
- `amount`: Amount in smallest unit (default: 1000000 = 1 YLDS)
- `recipient`: Recipient address (default: your address)

Example:
```bash
./mint_ylds.sh 5000000 0x123...  # Mint 5 YLDS to specific address
```

### Burn YLDS
```bash
./burn_ylds.sh <coin_object_id>
```
Burns the specified YLDS coin object.

### Add to Allow List
```bash
./add_to_allowlist.sh <address>
```
Adds an address to the compliance allow list.

## ⚙️ Configuration

### Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `SUI_RPC_URL` | Sui RPC endpoint | `http://localhost:9000` |
| `PACKAGE_ID` | YLDS package ID | Required |
| `POLL_INTERVAL` | Event polling interval | `5s` |
| `HTTP_PORT` | API server port | `8080` |
| `ENABLE_WEBSOCKET` | Enable WebSocket support | `true` |
| `TRACK_MINT_EVENTS` | Track mint events | `true` |
| `TRACK_BURN_EVENTS` | Track burn events | `true` |
| `TRACK_TRANSFER_EVENTS` | Track transfer events | `true` |
| `TRACK_COMPLIANCE_EVENTS` | Track compliance events | `true` |
| `LOG_LEVEL` | Logging level | `info` |

### Mainnet Configuration

For mainnet deployment, update your `.env`:
```bash
SUI_RPC_URL=https://fullnode.mainnet.sui.io:443
PACKAGE_ID=0x1e110392d22a68943fd92ce29f77ac0ba5d04ce256a2f38c04b4c586cd17ccc5
```

## 📊 Web Dashboard Features

- **Real-time Statistics** - Total events, minted amount, burned amount, current supply
- **Live Event Stream** - WebSocket-powered real-time event display
- **Event Filtering** - Toggle event types on/off
- **Event Details** - Comprehensive event information with transaction hashes
- **Connection Status** - WebSocket connection monitoring
- **Responsive Design** - Works on desktop and mobile

## 🔄 Event Data Structure

### Mint Event
```json
{
  "type": "mint",
  "data": {
    "receipt_id": "USDC:ETH:0x123...",
    "asset": "USDC",
    "chain": "ETH", 
    "tx_hash": "0x123...",
    "amount": 1000000,
    "recipient": "0xabc...",
    "minter": "0xdef...",
    "total_supply_after": 5000000,
    "timestamp": 1696118400,
    "sui_tx_hash": "ABC123..."
  },
  "timestamp": 1696118400,
  "sui_tx_hash": "ABC123..."
}
```

### Burn Event
```json
{
  "type": "burn",
  "data": {
    "amount": 500000,
    "burner": "0xabc...",
    "total_supply_after": 4500000,
    "timestamp": 1696118500,
    "sui_tx_hash": "DEF456..."
  },
  "timestamp": 1696118500,
  "sui_tx_hash": "DEF456..."
}
```

## 🚀 Production Deployment

### Docker Support
```dockerfile
FROM golang:1.21-alpine AS builder
WORKDIR /app
COPY . .
RUN go mod tidy && go build -o ylds-parser main.go imports.go

FROM alpine:latest
RUN apk --no-cache add ca-certificates
WORKDIR /root/
COPY --from=builder /app/ylds-parser .
COPY --from=builder /app/static ./static
CMD ["./ylds-parser"]
```

### Kubernetes Deployment
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ylds-parser
spec:
  replicas: 2
  selector:
    matchLabels:
      app: ylds-parser
  template:
    metadata:
      labels:
        app: ylds-parser
    spec:
      containers:
      - name: ylds-parser
        image: ylds-parser:latest
        ports:
        - containerPort: 8080
        env:
        - name: SUI_RPC_URL
          value: "https://fullnode.mainnet.sui.io:443"
        - name: PACKAGE_ID
          value: "0x1e110392d22a68943fd92ce29f77ac0ba5d04ce256a2f38c04b4c586cd17ccc5"
```

## 🔧 Development

### Add New Event Types
1. Define event struct in `main.go`
2. Add parsing logic in `processEvent()` method
3. Update web interface event rendering
4. Add API endpoint if needed

### Database Integration
Replace the in-memory `EventStore` with your preferred database:
- PostgreSQL
- MongoDB  
- Redis
- InfluxDB (for time-series data)

### Monitoring & Alerting
- Add Prometheus metrics
- Set up Grafana dashboards
- Configure alerts for unusual activity

## 📈 Performance Considerations

- Events are stored in memory (configurable limit)
- WebSocket clients are auto-cleaned on disconnect
- Polling interval is configurable
- Consider database storage for production
- Rate limiting may be needed for high-volume networks

## 🔐 Security Notes

- API endpoints have no authentication (add as needed)
- WebSocket accepts all origins (restrict for production)
- Environment variables may contain sensitive data
- Consider TLS termination for production deployments

## 📝 License

This service is part of the YLDS stablecoin system. See main project for licensing information.

---

**Service:** YLDS Cross-Chain Event Parser  
**Version:** 1.0.0  
**Updated:** October 1, 2025