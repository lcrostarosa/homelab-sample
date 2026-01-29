# Monitoring Stack

Complete observability solution for your homelab:
- **Prometheus** - Metrics collection and alerting
- **Grafana** - Beautiful dashboards and visualization
- **Loki** - Log aggregation (like Prometheus, but for logs)
- **Promtail** - Collects logs from Docker containers
- **Uptime Kuma** - Status page and uptime monitoring
- **Node Exporter** - Host system metrics
- **cAdvisor** - Container resource metrics

## Prerequisites

- Core stack running (for Traefik routing)
- Persistence stack running (optional, for Grafana database)
- Docker and Docker Compose installed

## Quick Start

1. Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```

2. Edit `.env` with your values:
   - Set your `DOMAIN`
   - Set `GRAFANA_PASSWORD`

3. Start the stack:
   ```bash
   docker compose up -d
   ```

4. Access services:
   - Grafana: `https://grafana.yourdomain.com`
   - Uptime Kuma: `https://status.yourdomain.com`
   - Prometheus: `https://prometheus.yourdomain.com` (auth required)

## Services

| Service | Port | Purpose |
|---------|------|---------|
| Prometheus | 9090 (localhost) | Metrics storage |
| Grafana | 3001 (localhost) | Dashboards |
| Loki | 3100 (internal) | Log storage |
| Promtail | - | Log collector |
| Uptime Kuma | 3002 (localhost) | Status page |
| Node Exporter | 9100 (internal) | Host metrics |
| cAdvisor | 8080 (internal) | Container metrics |

## Networks

| Network | Purpose |
|---------|---------|
| `monitoring-net` | Internal monitoring communication |
| `traefik-net` | External access via Traefik |
| `persistence-net` | Database access (optional) |

## Grafana Setup

### First Login

1. Navigate to `https://grafana.yourdomain.com`
2. Login with credentials from `.env`
3. Change password if prompted

### Pre-configured Datasources

- **Prometheus** - Default datasource for metrics
- **Loki** - Datasource for logs

### Recommended Dashboards

Import these from Grafana.com (Dashboard ID):
- **1860** - Node Exporter Full
- **893** - Docker and Container Metrics
- **13639** - Loki Dashboard
- **15489** - Traefik 3.x

## Uptime Kuma Setup

1. Navigate to `https://status.yourdomain.com`
2. Create admin account on first visit
3. Add monitors for your services

### Monitor Types
- HTTP(s) - Check web services
- TCP - Check ports
- Ping - Check hosts
- Docker - Check container health

## Adding Custom Metrics

### Prometheus Scrape Targets

Edit `prometheus/prometheus.yml`:

```yaml
scrape_configs:
  - job_name: 'my-service'
    static_configs:
      - targets: ['my-service:8080']
    metrics_path: /metrics  # default
```

### Loki Log Sources

Edit `promtail/promtail-config.yml`:

```yaml
scrape_configs:
  - job_name: my-app
    static_configs:
      - targets:
          - localhost
        labels:
          job: my-app
          __path__: /var/log/my-app/*.log
```

## Alerting

### Prometheus Alerts

Add rules to `prometheus/rules/`:

```yaml
# prometheus/rules/alerts.yml
groups:
  - name: example
    rules:
      - alert: HighCPUUsage
        expr: 100 - (avg(irate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 80
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "High CPU usage detected"
```

### Grafana Alerts

Use Grafana's built-in alerting for:
- Email notifications
- Slack/Discord webhooks
- PagerDuty integration

## Data Retention

| Service | Default Retention | Config Location |
|---------|-------------------|-----------------|
| Prometheus | 30 days | docker-compose.yml `--storage.tsdb.retention.time` |
| Loki | 31 days | loki-config.yml `limits_config.retention_period` |
| Grafana | Forever | Grafana UI or API |

## Backup

### Grafana
```bash
# Backup dashboards and settings
docker exec grafana grafana-cli admin export-dashboard > dashboards.json

# Or backup the entire data volume
docker run --rm -v grafana_data:/data -v $(pwd):/backup alpine tar czf /backup/grafana-backup.tar.gz /data
```

### Prometheus
```bash
# Snapshot (requires --web.enable-admin-api)
curl -X POST http://localhost:9090/api/v1/admin/tsdb/snapshot
```

## Troubleshooting

### No metrics appearing
- Check Prometheus targets: `http://localhost:9090/targets`
- Verify network connectivity between services
- Check container logs: `docker compose logs prometheus`

### No logs in Loki
- Check Promtail status: `docker compose logs promtail`
- Verify Docker socket is accessible
- Check Loki health: `curl http://localhost:3100/ready`

### Grafana can't connect to datasources
- Ensure services are on same network
- Check datasource URLs use container names (e.g., `prometheus:9090`)
