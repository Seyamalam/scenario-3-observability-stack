# Observability & Monitoring Stack

A complete lightweight observability setup for monitoring local web services using Prometheus, Node Exporter, and Grafana.

## 📋 Overview

This project demonstrates a production-ready monitoring stack that:
- Monitors a local Flask web service running in Docker
- Collects metrics like CPU, memory, and response time
- Visualizes metrics in a comprehensive Grafana dashboard
- Triggers alerts when the app becomes unhealthy or CPU > 70%
- Dispatches alerts via a custom bash script

## 🏗️ Architecture

```
┌─────────────┐     ┌──────────────┐     ┌─────────────┐
│  Demo App   │────▶│  Prometheus  │────▶│   Grafana   │
│ (Flask:5000)│     │   (:9090)    │     │   (:3000)   │
└─────────────┘     └──────────────┘     └─────────────┘
                           │
                           │ scrapes
                           ▼
                    ┌──────────────┐
                    │Node Exporter │
                    │   (:9100)    │
                    └──────────────┘
```

## 📦 Components

### 1. Demo Application (`app/`)
- **Technology**: Flask (Python)
- **Port**: 5000
- **Endpoints**:
  - `/` - Main endpoint
  - `/health` - Health check (randomly returns unhealthy for demo)
  - `/load` - CPU load simulation
  - `/metrics` - Prometheus metrics endpoint

**Metrics Exposed**:
- `app_requests_total` - Total HTTP requests
- `app_request_duration_seconds` - Request duration histogram
- `app_cpu_usage_percent` - Application CPU usage
- `app_memory_usage_bytes` - Application memory usage
- `app_health_status` - Health status (1=healthy, 0=unhealthy)

### 2. Prometheus
- **Port**: 9090
- **Purpose**: Metrics collection and alerting
- **Configuration**: `prometheus.yml`
- **Alert Rules**: `alert.rules.yml`

**Scrape Targets**:
- Demo App (every 10s)
- Node Exporter (every 10s)
- Prometheus itself (every 15s)

### 3. Node Exporter
- **Port**: 9100
- **Purpose**: System-level metrics collection (CPU, memory, disk, network)

### 4. Grafana
- **Port**: 3000
- **Credentials**: admin/admin
- **Dashboard**: Pre-configured with 10 visualization panels

### 5. Alert Dispatcher (`alert_dispatcher.sh`)
Bash script that:
- Queries Prometheus alerts API
- Logs active alerts with structured formatting
- Supports continuous monitoring or single-run mode
- Color-coded terminal output by severity

## 🚀 Quick Start

### Prerequisites
- Docker & Docker Compose
- Git
- jq (for alert dispatcher script)

### Installation

1. **Clone the repository**:
```bash
git clone <repository-url>
cd observability-stack
```

2. **Start all services**:
```bash
docker-compose up -d
```

3. **Verify services are running**:
```bash
docker-compose ps
```

All services should show "Up" status.

### Accessing Services

| Service | URL | Credentials |
|---------|-----|-------------|
| Demo App | http://localhost:5000 | - |
| Prometheus | http://localhost:9090 | - |
| Node Exporter | http://localhost:9100 | - |
| Grafana | http://localhost:3000 | admin/admin |

## 📊 Grafana Dashboard

The dashboard includes:

1. **App Health Status** - Real-time health indicator
2. **App CPU Usage** - Current CPU percentage with threshold alerts
3. **App Memory Usage** - Memory consumption over time
4. **Request Rate** - Requests per second
5. **CPU Usage Over Time** - Trend graph with 70% threshold line
6. **Request Duration Percentiles** - p50, p95, p99 latencies
7. **Request Rate by Endpoint** - Traffic distribution
8. **Node CPU Usage** - Host system CPU
9. **Node Memory Usage** - Host system memory
10. **Requests by Status Code** - Pie chart of HTTP statuses

### Importing Dashboard

The dashboard is automatically provisioned on startup. To manually import:

1. Open Grafana at http://localhost:3000
2. Login with admin/admin
3. Go to Dashboards → Import
4. Upload `grafana-dashboard.json`

## 🚨 Alert Rules

### Application Alerts

1. **AppUnhealthy**
   - Condition: `app_health_status == 0`
   - Duration: 30s
   - Severity: Critical

2. **HighCpuUsage**
   - Condition: `app_cpu_usage_percent > 70`
   - Duration: 1m
   - Severity: Warning

3. **AppDown**
   - Condition: `up{job="demo-app"} == 0`
   - Duration: 30s
   - Severity: Critical

4. **HighRequestDuration**
   - Condition: p95 latency > 500ms
   - Duration: 2m
   - Severity: Warning

### System Alerts

5. **NodeHighCpuUsage**
   - Condition: Node CPU > 70%
   - Duration: 2m
   - Severity: Warning

6. **NodeHighMemoryUsage**
   - Condition: Node Memory > 80%
   - Duration: 2m
   - Severity: Warning

## 🔔 Alert Dispatcher Script

### Usage

**Continuous monitoring** (checks every 30 seconds):
```bash
./alert_dispatcher.sh
```

**Single check**:
```bash
./alert_dispatcher.sh --once
```

**Custom configuration**:
```bash
./alert_dispatcher.sh \
  --host localhost \
  --port 9090 \
  --interval 15 \
  --log /tmp/alerts.log
```

**Options**:
- `-h, --host` - Prometheus host (default: localhost)
- `-p, --port` - Prometheus port (default: 9090)
- `-i, --interval` - Check interval in seconds (default: 30)
- `-l, --log` - Log file path (default: ./alerts.log)
- `-o, --once` - Run once and exit

### Output Example

```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
ALERT: HighCpuUsage
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  State:       firing
  Severity:    warning
  Service:     demo-app
  Active Since: 2024-01-15T10:30:00Z
  Value:       85.3
  Summary:     High CPU usage detected
  Description: CPU usage is above 70% (current value: 85.3%)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

## 🧪 Testing Alerts

### Trigger High CPU Alert
```bash
# Generate load by calling the /load endpoint multiple times
for i in {1..50}; do curl http://localhost:5000/load & done
```

### Trigger Health Alert
The health endpoint randomly returns unhealthy status (10% chance). Keep refreshing:
```bash
while true; do curl http://localhost:5000/health; sleep 1; done
```

### View Alerts in Prometheus
1. Open http://localhost:9090/alerts
2. See active alerts and their states

### Check Alerts with Script
```bash
./alert_dispatcher.sh --once
```

## 📁 Project Structure

```
observability-stack/
├── app/
│   ├── app.py              # Flask application
│   ├── requirements.txt    # Python dependencies
│   └── Dockerfile          # App container definition
├── grafana-provisioning/
│   ├── datasources/
│   │   └── prometheus.yml  # Prometheus datasource config
│   └── dashboards/
│       └── dashboard-provider.yml
├── docker-compose.yml      # Service orchestration
├── prometheus.yml          # Prometheus configuration
├── alert.rules.yml         # Alert rule definitions
├── grafana-dashboard.json  # Dashboard definition
├── alert_dispatcher.sh     # Alert monitoring script
└── README.md              # This file
```

## 🛠️ Maintenance

### View Logs
```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f prometheus
docker-compose logs -f app
docker-compose logs -f grafana
```

### Restart Services
```bash
docker-compose restart
```

### Stop Services
```bash
docker-compose down
```

### Rebuild App
```bash
docker-compose up -d --build app
```

### Clean Up
```bash
# Stop and remove containers, networks, volumes
docker-compose down -v
```

## 📈 Metrics Reference

### Application Metrics

| Metric | Type | Description |
|--------|------|-------------|
| `app_requests_total` | Counter | Total HTTP requests by method, endpoint, status |
| `app_request_duration_seconds` | Histogram | Request duration distribution |
| `app_cpu_usage_percent` | Gauge | Current CPU usage percentage |
| `app_memory_usage_bytes` | Gauge | Current memory usage in bytes |
| `app_health_status` | Gauge | Health status (1=healthy, 0=unhealthy) |

### Node Exporter Metrics (selected)

| Metric | Description |
|--------|-------------|
| `node_cpu_seconds_total` | CPU time by mode |
| `node_memory_MemTotal_bytes` | Total memory |
| `node_memory_MemAvailable_bytes` | Available memory |
| `node_filesystem_size_bytes` | Filesystem size |
| `node_network_receive_bytes_total` | Network received bytes |

## 🔍 Troubleshooting

### Service Won't Start
```bash
# Check for port conflicts
sudo lsof -i :5000 -i :9090 -i :3000 -i :9100

# Check container logs
docker-compose logs <service-name>
```

### Prometheus Not Scraping
1. Check `prometheus.yml` syntax
2. Verify service names match docker-compose
3. Check Prometheus targets: http://localhost:9090/targets

### Grafana Dashboard Not Loading
1. Verify Prometheus datasource is configured
2. Check Grafana logs: `docker-compose logs grafana`
3. Reimport dashboard manually

### Alert Dispatcher Not Working
```bash
# Check jq is installed
jq --version

# Test Prometheus connectivity
curl http://localhost:9090/-/healthy

# Check alerts API
curl http://localhost:9090/api/v1/alerts | jq
```

## 📝 Configuration Customization

### Modify Scrape Interval
Edit `prometheus.yml`:
```yaml
global:
  scrape_interval: 30s  # Change from 15s to 30s
```

### Add New Alert Rule
Edit `alert.rules.yml`:
```yaml
- alert: MyNewAlert
  expr: my_metric > threshold
  for: 5m
  labels:
    severity: warning
  annotations:
    summary: "Alert summary"
    description: "Alert description"
```

### Change Grafana Password
```bash
docker-compose exec grafana grafana-cli admin reset-admin-password newpassword
```

## 🎯 Learning Objectives Achieved

✅ Docker Compose multi-service orchestration  
✅ Prometheus metrics collection and scraping  
✅ Custom application instrumentation  
✅ Alert rule configuration  
✅ Grafana dashboard creation and provisioning  
✅ System monitoring with Node Exporter  
✅ Bash scripting for automation  
✅ API integration (Prometheus alerts API)  
✅ Log aggregation and structured logging  

## 📚 Additional Resources

- [Prometheus Documentation](https://prometheus.io/docs/)
- [Grafana Documentation](https://grafana.com/docs/)
- [Node Exporter Guide](https://github.com/prometheus/node_exporter)
- [Prometheus Client Python](https://github.com/prometheus/client_python)
- [PromQL Basics](https://prometheus.io/docs/prometheus/latest/querying/basics/)

## 🤝 Contributing

Feel free to submit issues and enhancement requests!

## 📄 License

MIT License - see LICENSE file for details

## 👤 Author

Created as part of observability and monitoring learning project.

---

**Happy Monitoring! 📊🚀**
