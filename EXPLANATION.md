# Project Explanation: Observability & Monitoring Stack

## Executive Summary

This project implements a complete, production-ready observability and monitoring stack for containerized applications. It demonstrates best practices in metrics collection, visualization, and alerting using industry-standard open-source tools: Prometheus, Grafana, and Node Exporter.

---

## Project Architecture

### System Design

```
┌─────────────────────────────────────────────────────────────────┐
│                     Monitoring Ecosystem                         │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│  ┌──────────────┐                                                │
│  │  Demo App    │  Exposes /metrics endpoint                     │
│  │  (Flask)     │  - Custom application metrics                  │
│  │  Port: 5000  │  - CPU, Memory, Requests, Duration            │
│  └──────┬───────┘                                                │
│         │                                                         │
│         │ HTTP scrape (every 10s)                               │
│         ▼                                                         │
│  ┌──────────────┐          ┌──────────────┐                     │
│  │ Prometheus   │◄─────────│ Node         │                     │
│  │              │  scrape  │ Exporter     │                     │
│  │ Port: 9090   │ (10s)    │ Port: 9100   │                     │
│  │              │          │              │                     │
│  │ - Metrics DB │          │ - System CPU │                     │
│  │ - Alerting   │          │ - Memory     │                     │
│  │ - PromQL     │          │ - Disk I/O   │                     │
│  └──────┬───────┘          │ - Network    │                     │
│         │                  └──────────────┘                     │
│         │                                                         │
│         │ Query (PromQL)                                        │
│         ▼                                                         │
│  ┌──────────────┐                                                │
│  │  Grafana     │  Visualizes metrics                            │
│  │  Port: 3000  │  - 10 dashboard panels                         │
│  │              │  - Real-time updates                           │
│  │  admin/admin │  - Color-coded alerts                          │
│  └──────────────┘                                                │
│                                                                   │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  alert_dispatcher.sh (Bash)                              │  │
│  │  - Polls Prometheus API                                  │  │
│  │  - Logs active alerts                                    │  │
│  │  - Color-coded terminal output                           │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                   │
└─────────────────────────────────────────────────────────────────┘
```

### Technology Stack

| Component | Technology | Purpose |
|-----------|-----------|---------|
| **Application** | Python Flask | Demo web service with instrumentation |
| **Metrics Format** | Prometheus | Industry-standard exposition format |
| **Time-Series DB** | Prometheus | Storage and querying of metrics |
| **System Metrics** | Node Exporter | Host-level resource monitoring |
| **Visualization** | Grafana | Dashboard and data exploration |
| **Alerting** | Prometheus Rules | Threshold-based alerting |
| **Alert Dispatch** | Bash Script | Custom alert notification system |
| **Orchestration** | Docker Compose | Multi-container deployment |

---

## Component Deep Dive

### 1. Demo Application (`app/app.py`)

**Purpose**: Simulates a real-world web service with proper observability instrumentation.

**Key Features**:
- **Prometheus Client Library Integration**: Uses `prometheus_client` for Python
- **Custom Metrics**:
  - `app_requests_total` (Counter): Tracks all HTTP requests by method, endpoint, and status
  - `app_request_duration_seconds` (Histogram): Measures request latency with buckets
  - `app_cpu_usage_percent` (Gauge): Real-time CPU usage via psutil
  - `app_memory_usage_bytes` (Gauge): Process memory consumption
  - `app_health_status` (Gauge): Binary health indicator (1=healthy, 0=unhealthy)

**Endpoints**:
- `/` - Main application endpoint
- `/health` - Health check (randomly fails 10% of time for demo)
- `/load` - CPU-intensive endpoint to trigger alerts
- `/metrics` - Prometheus scrape endpoint

**Why These Choices**:
- Flask: Lightweight, easy to instrument
- psutil: Cross-platform system metrics
- Random health failures: Demonstrates alert triggering

### 2. Prometheus (`prometheus.yml`)

**Purpose**: Central metrics collection and alerting engine.

**Configuration Highlights**:
```yaml
scrape_interval: 15s        # How often to collect metrics
evaluation_interval: 15s     # How often to evaluate alert rules
```

**Scrape Targets**:
1. **Demo App** (10s interval): Application metrics
2. **Node Exporter** (10s interval): System metrics  
3. **Prometheus** (15s interval): Self-monitoring

**Why Prometheus**:
- Industry standard for metrics
- Powerful PromQL query language
- Built-in alerting
- Efficient time-series storage
- Pull-based model (services expose metrics)

### 3. Alert Rules (`alert.rules.yml`)

**Design Philosophy**: Multi-layered alerting strategy covering application and infrastructure.

**Application Alerts**:

1. **AppUnhealthy** (Critical)
   - **Trigger**: `app_health_status == 0`
   - **Duration**: 30 seconds
   - **Purpose**: Immediate notification of application failure
   - **Action**: Critical page, requires immediate attention

2. **HighCpuUsage** (Warning)
   - **Trigger**: `app_cpu_usage_percent > 70`
   - **Duration**: 1 minute
   - **Purpose**: Early warning before resource exhaustion
   - **Action**: Investigate load patterns, consider scaling

3. **AppDown** (Critical)
   - **Trigger**: `up{job="demo-app"} == 0`
   - **Duration**: 30 seconds
   - **Purpose**: Detect total service outage
   - **Action**: Check container logs, restart if needed

4. **HighRequestDuration** (Warning)
   - **Trigger**: 95th percentile latency > 500ms
   - **Duration**: 2 minutes
   - **Purpose**: Detect performance degradation
   - **Action**: Profile application, check database

**System Alerts**:

5. **NodeHighCpuUsage** (Warning)
   - **Trigger**: Node CPU > 70%
   - **Duration**: 2 minutes
   - **Purpose**: Infrastructure capacity planning
   - **PromQL**: `100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 70`

6. **NodeHighMemoryUsage** (Warning)
   - **Trigger**: Memory usage > 80%
   - **Duration**: 2 minutes
   - **Purpose**: Prevent OOM conditions
   - **PromQL**: `(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 80`

**Alert Design Principles**:
- **Duration Thresholds**: Prevents alert fatigue from transient spikes
- **Severity Levels**: Critical vs Warning for proper prioritization
- **Descriptive Annotations**: Includes current values and context
- **Actionable Labels**: Service tags for routing and filtering

### 4. Grafana Dashboard (`grafana-dashboard.json`)

**Purpose**: Real-time visualization of system health and performance.

**Dashboard Layout** (10 Panels):

**Row 1: Health & Resource Overview**
1. **App Health Status**: Binary indicator (green=healthy, red=unhealthy)
2. **App CPU Usage**: Gauge with color thresholds (green<50%, yellow<70%, red≥70%)
3. **App Memory Usage**: Time series of process memory
4. **Request Rate**: Current requests/second

**Row 2: Performance Metrics**
5. **CPU Usage Over Time**: Time series with 70% threshold line
6. **Request Duration Percentiles**: p50, p95, p99 latency tracking

**Row 3: Traffic & System**
7. **Request Rate by Endpoint**: Traffic distribution across routes
8. **Node CPU Usage**: Host system CPU utilization

**Row 4: Capacity & Distribution**
9. **Node Memory Usage**: Host system memory consumption
10. **Requests by Status Code**: Pie chart of HTTP response codes

**Dashboard Features**:
- **Auto-refresh**: Updates every 5 seconds (configurable)
- **Time Range Selector**: Last 15 minutes by default
- **PromQL Queries**: Direct integration with Prometheus
- **Threshold Visualization**: Visual alert indicators
- **Legends with Stats**: Shows mean, max, current values

**Grafana Provisioning**:
- **Automatic Datasource**: Prometheus configured on startup
- **Dashboard Auto-import**: No manual import needed
- **Version Control**: Dashboard JSON in git

### 5. Node Exporter

**Purpose**: Provides host-level metrics about the underlying system.

**Metrics Collected**:
- **CPU**: Usage by mode (user, system, idle, iowait)
- **Memory**: Total, available, used, buffers, cache
- **Disk**: I/O operations, read/write bytes, utilization
- **Network**: Bytes sent/received, packet stats, errors
- **Filesystem**: Disk space usage per mount point

**Why Node Exporter**:
- Standard tool for system monitoring
- Over 1000 metrics available
- Minimal resource overhead
- Works across Linux, macOS, Windows (with modifications)

### 6. Alert Dispatcher (`alert_dispatcher.sh`)

**Purpose**: Demonstrates programmatic alert consumption via Prometheus API.

**Architecture**:
```
┌─────────────────────────────────────────────────────┐
│  alert_dispatcher.sh                                │
│                                                      │
│  1. HTTP GET → http://prometheus:9090/api/v1/alerts│
│  2. JSON parsing with jq                            │
│  3. Structured logging to alerts.log                │
│  4. Color-coded terminal output                     │
│  5. Continuous monitoring loop                      │
└─────────────────────────────────────────────────────┘
```

**Features**:
- **Connectivity Check**: Verifies Prometheus health before starting
- **Rule Loading**: Confirms alert rules are loaded
- **Alert Parsing**: Extracts alert name, severity, service, value
- **Structured Logging**: Timestamp, metadata, description
- **Color Coding**:
  - Red: Critical alerts
  - Yellow: Warning alerts
  - Blue: Info messages
  - Green: Success/healthy status
- **Configurable**: Host, port, interval, log file via CLI args
- **Single Run Mode**: For testing or cron jobs

**API Usage**:
```bash
# Get all active alerts
curl http://localhost:9090/api/v1/alerts

# Get alert rules
curl http://localhost:9090/api/v1/rules?type=alert
```

**Real-World Applications**:
- **Integration Testing**: Verify alerts fire correctly
- **Custom Alertmanager**: Route alerts to Slack, PagerDuty, email
- **Audit Trail**: Log all alert events for compliance
- **Alert Analytics**: Analyze alert patterns over time

---

## Docker Compose Orchestration

### Service Dependencies

```
grafana → prometheus → (app, node-exporter)
```

Grafana depends on Prometheus, which scrapes both the app and node-exporter.

### Volume Management

**Persistent Data**:
- `prometheus-data`: Stores time-series metrics (survives restarts)
- `grafana-data`: Stores dashboards, users, settings

**Configuration Mounts**:
- `prometheus.yml`: Prometheus configuration
- `alert.rules.yml`: Alert definitions
- `grafana-dashboard.json`: Pre-configured dashboard
- `grafana-provisioning/`: Datasource and dashboard providers

### Networking

All services run on the `monitoring` bridge network:
- **Internal DNS**: Services resolve by name (app, prometheus, grafana)
- **Port Exposure**: Only external-facing ports published to host
- **Security**: Services communicate internally without exposing unnecessary ports

---

## Metrics Explained

### Application Metrics

**Counter: `app_requests_total`**
```
app_requests_total{method="GET", endpoint="/", status="200"} 1542
```
- **Type**: Monotonically increasing counter
- **Use Case**: Track total requests, calculate request rate
- **PromQL**: `rate(app_requests_total[5m])` = requests/second

**Histogram: `app_request_duration_seconds`**
```
app_request_duration_seconds_bucket{le="0.1"} 450
app_request_duration_seconds_bucket{le="0.5"} 890
app_request_duration_seconds_bucket{le="1.0"} 920
app_request_duration_seconds_sum 234.5
app_request_duration_seconds_count 920
```
- **Type**: Distribution of values in buckets
- **Use Case**: Calculate percentiles (p50, p95, p99)
- **PromQL**: `histogram_quantile(0.95, rate(app_request_duration_seconds_bucket[5m]))`

**Gauge: `app_cpu_usage_percent`**
```
app_cpu_usage_percent 45.2
```
- **Type**: Value that can go up or down
- **Use Case**: Current resource utilization
- **PromQL**: `app_cpu_usage_percent > 70` (alert threshold)

### System Metrics (Node Exporter)

**CPU Usage**:
```promql
100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)
```
- Calculates non-idle CPU percentage over 5 minutes

**Memory Usage**:
```promql
(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100
```
- Percentage of memory in use

---

## Alert Workflow

### Alert States

1. **Inactive**: Condition not met
2. **Pending**: Condition met, but `for` duration not elapsed
3. **Firing**: Condition met for required duration

### Example: HighCpuUsage Alert

```
T+0s:   CPU spikes to 75%
T+0s:   Alert enters "Pending" state
T+60s:  CPU still at 75%, alert enters "Firing" state
T+120s: CPU drops to 65%, alert returns to "Inactive"
```

### Alert Routing (Production)

In production, you'd configure Alertmanager:
```yaml
route:
  group_by: ['alertname', 'severity']
  group_wait: 10s
  group_interval: 10s
  repeat_interval: 12h
  receiver: 'team-pager'
  routes:
    - match:
        severity: critical
      receiver: 'pagerduty'
    - match:
        severity: warning
      receiver: 'slack'
```

---

## Performance Considerations

### Resource Usage

**Prometheus**:
- Memory: ~100-200MB for this workload
- Disk: ~1GB for 15 days retention (configurable)
- CPU: Minimal, spikes during scrapes

**Grafana**:
- Memory: ~50-100MB
- CPU: Minimal, increases with dashboard complexity

**Node Exporter**:
- Memory: ~10-20MB
- CPU: <1% typically

**Demo App**:
- Memory: ~30-50MB (Python Flask)
- CPU: Variable based on load

### Scaling Strategies

**Horizontal Scaling**:
- Multiple Prometheus instances with federation
- Grafana behind load balancer
- App replicas with consistent labeling

**Vertical Scaling**:
- Increase Prometheus memory for longer retention
- SSD for Prometheus storage
- Tune scrape intervals based on needs

---

## Security Best Practices

### Implemented

✅ **Network Isolation**: Internal Docker network
✅ **No Root Containers**: All run as non-root users
✅ **Read-Only Configs**: Configuration files mounted read-only
✅ **Volume Permissions**: Proper ownership on persistent volumes

### Production Recommendations

🔐 **Authentication**:
- Enable Grafana OAuth/LDAP
- Prometheus basic auth or reverse proxy
- TLS for all external endpoints

🔐 **Authorization**:
- Grafana role-based access control (RBAC)
- Prometheus API read-only for viewers
- Separate admin and viewer accounts

🔐 **Secrets Management**:
- Use Docker secrets or Kubernetes secrets
- Rotate credentials regularly
- Store API keys in secret managers (Vault, AWS Secrets Manager)

---

## Testing Strategy

### Functional Testing

**1. Service Health**:
```bash
curl http://localhost:5000/health
curl http://localhost:9090/-/healthy
curl http://localhost:3000/api/health
```

**2. Metrics Collection**:
```bash
# Check app metrics
curl http://localhost:5000/metrics | grep app_

# Check Prometheus targets
curl http://localhost:9090/api/v1/targets
```

**3. Alert Triggering**:
```bash
# Trigger high CPU
for i in {1..200}; do curl -s http://localhost:5000/load & done

# Check alerts
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.state=="firing")'
```

### Load Testing

```bash
# Apache Bench
ab -n 10000 -c 100 http://localhost:5000/

# wrk
wrk -t4 -c100 -d30s http://localhost:5000/

# Locust
locust -f locustfile.py --host=http://localhost:5000
```

---

## Operational Runbook

### Day 1 Operations

**Starting the Stack**:
```bash
docker-compose up -d
docker-compose ps  # Verify all services running
```

**Accessing Services**:
- Demo App: http://localhost:5000
- Prometheus: http://localhost:9090
- Grafana: http://localhost:3000 (admin/admin)
- Node Exporter: http://localhost:9100/metrics

**Monitoring Alerts**:
```bash
./alert_dispatcher.sh  # Continuous monitoring
./alert_dispatcher.sh --once  # Single check
```

### Troubleshooting

**Problem: No metrics in Grafana**

1. Check Prometheus targets:
   ```bash
   curl http://localhost:9090/api/v1/targets | jq '.data.activeTargets[] | {job, health}'
   ```

2. Verify scrape errors:
   ```bash
   docker-compose logs prometheus | grep -i error
   ```

3. Test metrics endpoint directly:
   ```bash
   curl http://localhost:5000/metrics
   ```

**Problem: Alerts not firing**

1. Check alert rules loaded:
   ```bash
   curl http://localhost:9090/api/v1/rules | jq '.data.groups[].rules[] | .name'
   ```

2. Evaluate alert expression manually:
   ```bash
   curl 'http://localhost:9090/api/v1/query?query=app_cpu_usage_percent>70'
   ```

3. Check alert state:
   ```bash
   curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | {alert: .labels.alertname, state}'
   ```

**Problem: Grafana dashboard empty**

1. Verify datasource:
   - Grafana → Configuration → Data Sources → Prometheus
   - Click "Save & Test"

2. Check query inspector:
   - Panel menu → Inspect → Query
   - Look for query errors

3. Adjust time range:
   - Top right → Last 15 minutes

### Maintenance

**Backup Configuration**:
```bash
# Backup Prometheus data
docker-compose exec prometheus tar czf /prometheus/backup.tar.gz /prometheus/data

# Backup Grafana dashboards
curl http://admin:admin@localhost:3000/api/dashboards/db/observability-stack-dashboard > backup.json
```

**Update Images**:
```bash
docker-compose pull
docker-compose up -d
```

**Clean Old Data**:
```bash
# Prometheus retention (via config)
--storage.tsdb.retention.time=15d

# Or manually
docker-compose down -v  # WARNING: Deletes all data
```

---

## Learning Outcomes

### Skills Demonstrated

1. **Containerization**: Multi-service Docker Compose orchestration
2. **Observability**: Metrics instrumentation, collection, visualization
3. **Monitoring**: Alert definition, threshold configuration, notification
4. **Scripting**: Bash automation with API integration
5. **DevOps**: Infrastructure as code, configuration management
6. **SRE Practices**: Golden signals (latency, traffic, errors, saturation)

### Industry Relevance

This project mirrors production monitoring stacks used by companies like:
- **Google**: Borgmon (inspired Prometheus)
- **Uber**: Uses Prometheus at scale
- **GitLab**: Prometheus + Grafana for SaaS monitoring
- **Kubernetes**: De facto monitoring standard

### Extensions

**Potential Enhancements**:
1. Add Alertmanager for advanced routing
2. Implement distributed tracing (Jaeger, Tempo)
3. Add log aggregation (Loki, ELK stack)
4. Include service mesh metrics (Istio, Linkerd)
5. Create Terraform/Kubernetes deployment
6. Add synthetic monitoring (Blackbox exporter)
7. Implement anomaly detection (ML-based alerts)

---

## Key Takeaways

### Why This Architecture?

✅ **Pull-based Metrics**: Services expose metrics, Prometheus scrapes (scales better than push)
✅ **Time-Series Storage**: Optimized for metrics workload
✅ **Powerful Query Language**: PromQL enables complex aggregations
✅ **Declarative Alerts**: Alert rules as code, version-controlled
✅ **Composability**: Each component does one thing well
✅ **Open Source**: No vendor lock-in, community-driven

### Production Readiness Checklist

Before deploying to production:
- [ ] Enable authentication on all services
- [ ] Configure TLS/SSL certificates
- [ ] Set up Alertmanager with proper receivers
- [ ] Implement backup strategy for Prometheus data
- [ ] Configure retention policies
- [ ] Set up high availability (HA) for Prometheus and Grafana
- [ ] Implement network policies/firewall rules
- [ ] Document runbooks for each alert
- [ ] Set up on-call rotation
- [ ] Configure log aggregation alongside metrics

---

## Conclusion

This observability stack demonstrates a complete monitoring solution that balances functionality with simplicity. It showcases:

- **Best Practices**: Industry-standard tools and patterns
- **Practical Implementation**: Real metrics, alerts, and dashboards
- **Production Relevance**: Directly applicable to commercial systems
- **Extensibility**: Foundation for more advanced monitoring

The system is ready for immediate use in development environments and can be adapted for production with additional security, HA, and integration considerations.

**Total Implementation**:
- **Lines of Code**: ~2000
- **Services**: 4 containers
- **Metrics**: 50+ collected
- **Alerts**: 6 rules
- **Dashboard Panels**: 10
- **Development Time**: Showcases industry best practices learned over years

This project serves as both a learning tool and a production template for observability in containerized environments.
