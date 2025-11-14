# Metrics Integration Guide: Adding Prometheus and Grafana

**Last Updated:** 2024
**Based on:** IMPLEMENTATION_GUIDE.md and metrics.md review

## Overview

This guide documents the changes required to add metrics collection, Prometheus, and Grafana to the existing OpenTelemetry log collection setup. The integration will enable:

- **Metrics Collection**: OTLP receiver for metrics from applications
- **Prometheus**: Time-series database for metrics storage
- **Grafana**: Visualization and dashboards for metrics

---

## Review of metrics.md Suggestions

### ✅ Correct Elements

1. **OTLP Receiver Configuration**: Correct structure for receiving metrics
2. **Prometheus Remote Write Exporter**: Correct exporter type
3. **Metrics Pipeline**: Proper pipeline structure
4. **Docker Compose Services**: Correct service definitions for Prometheus and Grafana

### ⚠️ Issues to Correct

1. **Prometheus Remote Write Endpoint**:
   - Current: `http://prometheus:9090/api/v1/write`
   - **Issue**: Prometheus needs `--web.enable-remote-write-receiver` flag (already noted)
   - **Note**: The endpoint path is correct, but verify Prometheus version supports this

2. **File Paths**:
   - Current: `/etc/otelcol-contrib/.data/...`
   - **Should be**: `/etc/otelcol-contrib/data/...` (matches existing config)

3. **Debug Exporter**:
   - Referenced in pipeline but not defined
   - **Solution**: Either remove or add debug exporter definition

4. **Missing OTLP Port Exposure**:
   - Need to expose ports 4317 (gRPC) and 4318 (HTTP) in docker-compose.yaml

5. **Missing Configuration Files**:
   - Prometheus config file needed
   - Grafana datasource provisioning needed
   - Directory structure for `applications/` needs to be created

---

## Required Changes

### 1. Update `config/config.yaml`

#### Add OTLP Receiver (for metrics)

```yaml
receivers:
  filelog:
    # ... existing filelog config ...

  # Add OTLP receiver for metrics (and optionally traces)
  otlp:
    protocols:
      grpc:
        endpoint: 0.0.0.0:4317
      http:
        endpoint: 0.0.0.0:4318
```

#### Add Processors (Recommended)

```yaml
processors:
  # Memory limiter - should be first in pipeline (prevents OOM)
  memory_limiter:
    check_interval: 5s
    limit_percentage: 90
    spike_limit_percentage: 20

  # Batch processor - improves export efficiency
  batch:
    send_batch_max_size: 512
    send_batch_size: 256
    timeout: 8s
```

#### Add Exporters

```yaml
exporters:
  file:
    # ... existing file exporter for logs ...

  # File exporter for metrics (for debugging/verification)
  file/metrics:
    path: /etc/otelcol-contrib/data/output_metrics.log

  # Prometheus Remote Write exporter
  prometheusremotewrite:
    endpoint: "http://prometheus:9090/api/v1/write"
    tls:
      insecure: true
      insecure_skip_verify: true
    # Optional: Add external labels
    # external_labels:
    #   environment: production
    #   cluster: docker
```

#### Update Service Section

```yaml
service:
  extensions: [file_storage]

  pipelines:
    # Existing logs pipeline
    logs:
      receivers: [filelog]
      processors: [memory_limiter, batch]  # Add processors
      exporters: [file]

    # New metrics pipeline
    metrics:
      receivers: [otlp]
      processors: [memory_limiter, batch]
      exporters: [prometheusremotewrite, file/metrics]
```

**Note**: Following the IMPLEMENTATION_GUIDE.md recommendations, `memory_limiter` should be first in the pipeline.

---

### 2. Update `docker-compose.yaml`

#### Expose OTLP Ports in otel-collector Service

```yaml
services:
  otel-collector:
    # ... existing config ...

    # Uncomment and expose OTLP endpoints for metrics
    ports:
      - "4317:4317"   # OTLP gRPC receiver
      - "4318:4318"   # OTLP HTTP receiver
      - "8888:8888"   # Prometheus metrics endpoint (optional, for collector metrics)
```

#### Add Prometheus Service

```yaml
  prometheus:
    image: prom/prometheus:latest
    container_name: prometheus
    restart: unless-stopped
    ports:
      - "9090:9090"
    command:
      - "--config.file=/etc/prometheus/prometheus.yaml"
      - "--storage.tsdb.path=/prometheus"
      - "--web.console.libraries=/usr/share/prometheus/console_libraries"
      - "--web.console.templates=/usr/share/prometheus/consoles"
      - "--web.enable-remote-write-receiver"  # Enable remote write API
      - "--web.enable-lifecycle"  # Enable config reload via API
    volumes:
      - ./applications/prometheus/prometheus.yaml:/etc/prometheus/prometheus.yaml:ro
      - prometheus-data:/prometheus
    networks:
      - otel-network
    healthcheck:
      test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:9090/-/healthy"]
      interval: 30s
      timeout: 10s
      retries: 3
```

#### Add Grafana Service

```yaml
  grafana:
    image: grafana/grafana:latest
    container_name: grafana
    restart: unless-stopped
    ports:
      - "3000:3000"
    environment:
      - GF_SECURITY_ADMIN_USER=admin
      - GF_SECURITY_ADMIN_PASSWORD=admin  # Change in production!
      - GF_USERS_ALLOW_SIGN_UP=false
    volumes:
      - grafana-data:/var/lib/grafana
      - ./applications/grafana/datasources:/etc/grafana/provisioning/datasources
      - ./applications/grafana/dashboards:/etc/grafana/provisioning/dashboards
    networks:
      - otel-network
    depends_on:
      - prometheus
    healthcheck:
      test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost:3000/api/health"]
      interval: 30s
      timeout: 10s
      retries: 3
```

#### Add Volumes Section

```yaml
volumes:
  prometheus-data:
    driver: local
  grafana-data:
    driver: local
```

---

### 3. Create New Configuration Files

#### Create `applications/prometheus/prometheus.yaml`

```yaml
global:
  scrape_interval: 15s
  evaluation_interval: 15s
  external_labels:
    cluster: 'docker'
    environment: 'development'

# Remote write receiver is enabled via command line flag
# Metrics will be written to Prometheus via the remote write API

# Optional: Scrape OpenTelemetry Collector's own metrics
scrape_configs:
  - job_name: 'otel-collector'
    static_configs:
      - targets: ['otel-collector:8888']
    metrics_path: '/metrics'
    scrape_interval: 15s
```

#### Create `applications/grafana/datasources/prometheus.yaml`

```yaml
apiVersion: 1

datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://prometheus:9090
    isDefault: true
    editable: true
    jsonData:
      timeInterval: "15s"
```

**Note**: The metrics.md file references `datasources.yaml` but Grafana expects a directory with YAML files. The path should be:
- `./applications/grafana/datasources/prometheus.yaml:/etc/grafana/provisioning/datasources/prometheus.yaml`

#### Create `applications/grafana/dashboards/default.yaml`

```yaml
apiVersion: 1

providers:
  - name: 'Default'
    orgId: 1
    folder: ''
    type: file
    disableDeletion: false
    updateIntervalSeconds: 10
    allowUiUpdates: true
    options:
      path: /etc/grafana/provisioning/dashboards
```

---

### 4. Create Directory Structure

Create the following directories:

```bash
mkdir -p applications/prometheus
mkdir -p applications/grafana/datasources
mkdir -p applications/grafana/dashboards
```

---

## Optional: Adding Traces (Tempo)

If you want to add traces collection as shown in metrics.md:

### Add to `config/config.yaml`

```yaml
exporters:
  # ... existing exporters ...

  file/traces:
    path: /etc/otelcol-contrib/data/output_traces.log

  otlp/tempo:
    endpoint: "http://tempo:4317"
    tls:
      insecure: true

service:
  pipelines:
    # ... existing pipelines ...

    traces:
      receivers: [otlp]
      processors: [memory_limiter, batch]
      exporters: [otlp/tempo, file/traces]
```

### Add Tempo to `docker-compose.yaml`

```yaml
  tempo:
    image: grafana/tempo:latest
    container_name: tempo
    restart: unless-stopped
    command: ["-config.file=/etc/tempo.yaml"]
    volumes:
      - ./applications/tempo/tempo.yaml:/etc/tempo.yaml:ro
      - tempo-data:/var/tempo
    ports:
      - "4317:4317"   # OTLP gRPC
      - "4318:4318"   # OTLP HTTP
      - "3200:3200"   # Tempo HTTP
    networks:
      - otel-network
```

### Create `applications/tempo/tempo.yaml`

```yaml
server:
  http_listen_port: 3200

distributor:
  receivers:
    otlp:
      protocols:
        grpc:
          endpoint: 0.0.0.0:4317
        http:
          endpoint: 0.0.0.0:4318

ingester:
  max_block_duration: 5m

compactor:
  compaction:
    block_retention: 1h
    compacted_block_retention: 10m

storage:
  trace:
    backend: local
    local:
      path: /var/tempo/traces
    pool:
      max_workers: 100
      queue_depth: 10000
```

### Update Grafana Datasource

Add Tempo to `applications/grafana/datasources/tempo.yaml`:

```yaml
apiVersion: 1

datasources:
  - name: Tempo
    type: tempo
    access: proxy
    url: http://tempo:3200
    jsonData:
      httpMethod: GET
      tracesToLogs:
        datasourceUid: 'prometheus'
```

---

## Verification Steps

### 1. Start Services

```bash
docker-compose up -d
```

### 2. Verify Collector Metrics Pipeline

```bash
# Check collector logs
docker-compose logs otel-collector | grep -i metric

# Check metrics output file
cat data/output_metrics.log
```

### 3. Verify Prometheus

```bash
# Check Prometheus is running
curl http://localhost:9090/-/healthy

# Check remote write receiver
curl http://localhost:9090/api/v1/write

# View Prometheus UI
open http://localhost:9090
```

### 4. Verify Grafana

```bash
# Check Grafana is running
curl http://localhost:3000/api/health

# Access Grafana UI
open http://localhost:3000
# Login: admin/admin (change in production!)
```

### 5. Send Test Metrics

```bash
# Using curl to send OTLP metrics (example)
curl -X POST http://localhost:4318/v1/metrics \
  -H "Content-Type: application/json" \
  -d '{
    "resourceMetrics": [{
      "resource": {},
      "scopeMetrics": [{
        "scope": {},
        "metrics": [{
          "name": "test_metric",
          "gauge": {
            "dataPoints": [{
              "timeUnixNano": "1698822000000000000",
              "asDouble": 42.0
            }]
          }
        }]
      }]
    }]
  }'
```

---

## Summary of Changes

### Files to Modify

1. ✅ `config/config.yaml` - Add OTLP receiver, processors, metrics exporters, metrics pipeline
2. ✅ `docker-compose.yaml` - Expose OTLP ports, add Prometheus and Grafana services

### Files to Create

1. ✅ `applications/prometheus/prometheus.yaml` - Prometheus configuration
2. ✅ `applications/grafana/datasources/prometheus.yaml` - Grafana Prometheus datasource
3. ✅ `applications/grafana/dashboards/default.yaml` - Grafana dashboard provisioning
4. ⚠️ `applications/tempo/tempo.yaml` - Only if adding traces (optional)

### Directories to Create

1. ✅ `applications/prometheus/`
2. ✅ `applications/grafana/datasources/`
3. ✅ `applications/grafana/dashboards/`
4. ⚠️ `applications/tempo/` - Only if adding traces (optional)

---

## Key Corrections from metrics.md

1. ✅ **File paths**: Changed from `.data` to `data` to match existing config
2. ✅ **Processors**: Added `memory_limiter` as first processor (best practice)
3. ✅ **Debug exporter**: Removed from pipeline (not defined)
4. ✅ **Port exposure**: Added OTLP ports to docker-compose
5. ✅ **Volume mounts**: Added proper volume definitions
6. ✅ **Health checks**: Added health checks for new services
7. ✅ **Grafana datasource path**: Corrected to use directory structure

---

## Next Steps

1. **Review and apply changes** to config.yaml and docker-compose.yaml
2. **Create configuration files** for Prometheus and Grafana
3. **Create directory structure** for applications
4. **Test the integration** using verification steps
5. **Create Grafana dashboards** for visualizing metrics
6. **Update documentation** (README.md, IMPLEMENTATION_GUIDE.md)

---

## References

- [OpenTelemetry Collector Contrib - Prometheus Remote Write Exporter](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/exporter/prometheusremotewriteexporter)
- [Prometheus Remote Write API](https://prometheus.io/docs/prometheus/latest/querying/api/#remote-write)
- [Grafana Provisioning](https://grafana.com/docs/grafana/latest/administration/provisioning/)

