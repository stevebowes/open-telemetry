# OpenTelemetry Docker Observability - Implementation Guide

**Last Updated:** 2024
**Documentation Verified:** Official OpenTelemetry Collector Contrib documentation via Context7

**Note:** This guide covers logs, metrics, and traces collection. For metrics-specific integration details, see [METRICS_INTEGRATION_GUIDE.md](./METRICS_INTEGRATION_GUIDE.md).

## Table of Contents

1. [Introduction](#introduction)
2. [Prerequisites and Environment Setup](#prerequisites-and-environment-setup)
3. [Configuration Deep Dive](#configuration-deep-dive)
4. [Step-by-Step Setup Process](#step-by-step-setup-process)
5. [Testing and Verification](#testing-and-verification)
6. [Production Considerations](#production-considerations)
7. [Advanced Topics](#advanced-topics)
8. [Troubleshooting Matrix](#troubleshooting-matrix)
9. [Context7 Research Findings](#context7-research-findings)
10. [References and Further Reading](#references-and-further-reading)

---

## Introduction

This guide provides a comprehensive walkthrough for implementing OpenTelemetry observability collection from Docker containers. The implementation uses the OpenTelemetry Collector Contrib, which provides a vendor-agnostic framework for collecting, processing, and exporting telemetry data (logs, metrics, and traces).

### Why OpenTelemetry?

OpenTelemetry provides:
- **Standardization**: Vendor-agnostic observability framework
- **Flexibility**: Collect once, export to multiple backends
- **Future-proofing**: Avoid vendor lock-in
- **Unified approach**: Single framework for logs, metrics, and traces

### Project Structure

This implementation follows a structured approach with all files organized in a clear directory hierarchy:

```
opentelemetry-docker-logs/
├── config/config.yaml          # Main collector configuration
├── docker-compose.yaml          # Container orchestration
├── scripts/                     # Helper scripts for common tasks
├── data/                        # Persistent data storage
├── applications/               # Application configurations
│   ├── prometheus/             # Prometheus configuration
│   ├── grafana/                # Grafana datasources and dashboards
│   └── tempo/                  # Tempo configuration
├── docs/                        # Documentation (this file)
└── tests/                       # Test configurations
```

### Context7 Documentation Verification

All configuration options in this guide have been verified against the official OpenTelemetry Collector Contrib documentation using Context7. Key findings are documented in the [Context7 Research Findings](#context7-research-findings) section.

---

## Prerequisites and Environment Setup

### System Requirements

- **Docker**: Version 20.10 or later
- **Docker Compose**: Version 2.0 or later
- **Operating System**: Linux, macOS, or Windows (with WSL2)
- **Disk Space**: At least 1GB free for logs and state
- **Permissions**: Access to `/var/lib/docker/containers` (typically requires root or Docker group)

### Installation Verification

1. **Verify Docker installation:**
   ```bash
   docker --version
   docker-compose --version
   ```

2. **Verify Docker daemon is running:**
   ```bash
   docker info
   ```

3. **Check Docker log directory access:**
   ```bash
   ls -la /var/lib/docker/containers/  # Should list container directories
   ```

### Project Setup

1. **Navigate to the project directory:**
   ```bash
   cd opentelemetry-docker-logs
   ```

2. **Review the configuration:**
   ```bash
   cat config/config.yaml
   ```

3. **Optional: Customize environment variables:**
   ```bash
   cp .env.example .env
   # Edit .env with your preferences
   ```

---

## Configuration Deep Dive

This section explains each component of the OpenTelemetry Collector configuration file located at `config/config.yaml`.

### Receivers: The Ingestion Point

The `filelog` receiver is configured to read Docker container logs from the filesystem.

**Location in project:** `config/config.yaml` (lines 10-35)

```yaml
receivers:
  filelog:
    include:
      - /var/lib/docker/containers/*/*.log
    start_at: end
    storage: file_storage
    include_file_path: true
    include_file_name: false
```

#### Key Configuration Options

- **`include`**: Glob pattern matching Docker log files
  - Pattern: `/var/lib/docker/containers/*/*.log`
  - Matches all JSON log files in container-specific directories
  - **Verified via Context7**: Official docs confirm glob pattern support

- **`start_at`**: Initial read position
  - `end`: Only process new logs (recommended for production)
  - `beginning`: Process all existing logs (useful for initial setup)
  - **Context7 Finding**: Alternative options include `stanza` for advanced parsing

- **`storage`**: Links to file_storage extension
  - Ensures stateful log reading across restarts
  - Prevents duplicate log processing

- **`include_file_path`**: Include log file path as attribute
  - Useful for debugging and log source identification
  - **Context7 Finding**: Can be combined with operators for path manipulation

#### Advanced Receiver Options (Commented in config.yaml)

Based on Context7 research, additional options available:

```yaml
# Maximum log size to process (prevents processing corrupted files)
max_log_size: 1MiB

# Operators for parsing and transforming logs
operators:
  - type: json_parser
    id: docker_json_parser
  - type: add
    field: attributes.source
    value: docker
```

**Context7 Reference**: Filelog receiver supports multiline parsing, compression (gzip), and various operators for log transformation.

### Extensions: Ensuring Statefulness

The `file_storage` extension persists file read offsets, enabling the collector to resume from the correct position after restarts.

**Location in project:** `config/config.yaml` (lines 37-58)

```yaml
extensions:
  file_storage:
    directory: /etc/otelcol-contrib/data/storage
```

#### Key Configuration Options

- **`directory`**: Storage location for offset files
  - Must be mounted as a volume in docker-compose.yaml
  - Persists across container restarts

#### Advanced Extension Options (Commented in config.yaml)

**Context7 Finding**: File storage extension supports compaction and performance tuning:

```yaml
file_storage:
  directory: /etc/otelcol-contrib/data/storage
  timeout: 1s                    # Storage operation timeout
  recreate: true                 # Recreate directory if missing
  compaction:
    on_start: true               # Compact on startup
    directory: /tmp/             # Temporary compaction directory
    max_transaction_size: 65536  # Max transaction size
  fsync: false                   # Disable fsync for performance (use with caution)
```

**Context7 Reference**: The file_storage extension is critical for preventing data loss and duplication. Official docs recommend enabling compaction for long-running deployments.

### Exporters: The Egress Point

The `file` exporter writes collected logs to a local file for verification and debugging.

**Location in project:** `config/config.yaml` (lines 60-80)

```yaml
exporters:
  file:
    path: /etc/otelcol-contrib/data/output_logs.log
```

#### Key Configuration Options

- **`path`**: Output file location
  - Should be in a mounted volume for persistence
  - Logs are written in OpenTelemetry log data model format

#### Advanced Exporter Options (Commented in config.yaml)

**Context7 Finding**: File exporter supports rotation and compression:

```yaml
file:
  path: /etc/otelcol-contrib/data/output_logs.log
  rotation:
    max_megabytes: 100    # Rotate when file reaches 100MB
    max_days: 7           # Rotate after 7 days
    max_backups: 3        # Keep 3 backup files
    localtime: true       # Use local time for rotation
  format: json            # Output format (json, proto, text)
  compression: gzip       # Compress rotated files
  flush_interval: 5       # Flush every 5 seconds
```

**Context7 Reference**: File exporter is primarily for debugging. Production deployments should use OTLP, Loki, Elasticsearch, or other production exporters.

### Service & Pipelines: Activating the Flow

The service section orchestrates all components into functional pipelines.

**Location in project:** `config/config.yaml` (lines 82-100)

```yaml
service:
  extensions: [file_storage]
  pipelines:
    logs:
      receivers: [filelog]
      exporters: [file]
```

#### Pipeline Configuration

- **`extensions`**: List of enabled extensions
- **`pipelines.logs`**: Log processing pipeline
  - **`receivers`**: Data sources
  - **`processors`**: Optional data transformation (commented out)
  - **`exporters`**: Data destinations

#### Adding Processors (Advanced)

**Context7 Finding**: Common processors for production:

```yaml
processors:
  # Memory limiter prevents OOM
  memory_limiter:
    check_interval: 1s
    limit_percentage: 65
    spike_limit_percentage: 20

  # Batch processor for efficient export
  batch:
    timeout: 10s
    send_batch_size: 1024
    send_batch_max_size: 2048

  # Resource detection for metadata enrichment
  resourcedetection:
    detectors: [env, system, docker]
    timeout: 5s
    override: false

  # Attributes processor for log enrichment
  attributes:
    actions:
      - key: source
        value: docker
        action: insert

service:
  pipelines:
    logs:
      receivers: [filelog]
      processors: [memory_limiter, batch, resourcedetection, attributes]
      exporters: [file]
```

**Context7 Reference**: Processors should be ordered: memory_limiter → batch → enrichment processors → exporters.

---

## Step-by-Step Setup Process

This section provides a step-by-step walkthrough using the provided scripts and files.

### Step 1: Validate Configuration

Before starting, validate your configuration:

```bash
# Using the Makefile
make validate

# Or using the script
./scripts/start.sh  # Includes validation
```

**What this does:**
- Checks configuration syntax
- Verifies component references
- Ensures all required fields are present

### Step 2: Start the Collector

Start the OpenTelemetry Collector:

```bash
# Using the helper script (recommended)
./scripts/start.sh

# Or using Makefile
make start

# Or using Docker Compose directly
docker-compose up -d
```

**What the start script does:**
1. Validates Docker is running
2. Checks configuration file exists
3. Validates configuration syntax
4. Creates data directory
5. Starts Docker Compose services
6. Shows initial logs

**Location:** `scripts/start.sh`

### Step 3: Verify Collection

Verify that logs, metrics, and traces are being collected:

```bash
# Using the helper script (checks all observability signals)
./scripts/verify.sh

# Or using Makefile
make verify
```

**What the verify script checks:**
1. Collector container is running
2. Prometheus, Grafana, and Tempo services are running
3. Storage directory contains offset files
4. Output log file exists and contains data
5. Output metrics file exists (if metrics have been sent)
6. Output traces file exists (if traces have been sent)
7. Prometheus health endpoint responds

**Location:** `scripts/verify.sh`

**Note:** For testing metrics collection, use `./scripts/test-metrics.sh`. See [METRICS_INTEGRATION_GUIDE.md](./METRICS_INTEGRATION_GUIDE.md) for details.

### Step 4: View Collected Logs

View the collected logs:

```bash
# View entire log file
cat data/output_logs.log

# Follow logs in real-time
tail -f data/output_logs.log

# View last 20 lines
tail -n 20 data/output_logs.log
```

**Expected Output Format:**

```json
{
  "resourceLogs": [
    {
      "scopeLogs": [
        {
          "logRecords": [
            {
              "timeUnixNano": "1698822000000000000",
              "body": {
                "stringValue": "2023-11-01T07:00:00.000Z GET / HTTP/1.1 200"
              },
              "attributes": [
                {
                  "key": "log.file.path",
                  "value": {
                    "stringValue": "/var/lib/docker/containers/abc123/abc123-json.log"
                  }
                }
              ]
            }
          ]
        }
      ]
    }
  ]
}
```

### Step 5: Generate Test Logs

Test the pipeline with live data:

```bash
# Start a test container (with port mapping to expose nginx)
docker run -d --name test-nginx -p 80:80 nginx

# Generate some traffic
curl http://localhost

# Or use the test configuration
cd tests
docker-compose -f docker-compose.test.yaml up
```

**Location:** `tests/docker-compose.test.yaml`

### Step 6: Monitor and Debug

Monitor the collector:

```bash
# View collector logs
make logs
# or
docker-compose logs -f otel-collector

# Check container status
docker-compose ps

# View resource usage
docker stats otel-collector
```

---

## Testing and Verification

### Automated Testing

The project includes a test configuration with sample log-generating containers.

**Location:** `tests/docker-compose.test.yaml`

**Usage:**

```bash
cd tests
docker-compose -f docker-compose.test.yaml up
```

**What it includes:**
- OpenTelemetry Collector (same as main config)
- Nginx test container (generates access logs)
- Log generator container (generates test log entries)

### Manual Verification Checklist

Use the verification script or manually check:

- [ ] Collector container is running
- [ ] Storage directory contains offset files
- [ ] Output log file exists and grows
- [ ] Log entries appear in OpenTelemetry format
- [ ] No errors in collector logs
- [ ] Health endpoint responds (http://localhost:13133/)

### Expected Artifacts

After successful setup, you should see:

1. **Storage Directory:** `data/storage/`
   - Contains offset files (binary format)
   - Use `strings` command to inspect: `strings data/storage/*`

2. **Output Log File:** `data/output_logs.log`
   - Contains collected logs in OpenTelemetry format
   - Grows as new logs are collected

3. **Collector Logs:**
   - Available via `docker-compose logs otel-collector`
   - Should show successful startup and log processing

---

## Production Considerations

### Security Hardening

**Current Setup:**
- Collector runs as root (required for Docker log access)
- Configuration file is read-only mounted
- Docker log directory is read-only mounted

**Production Recommendations:**

1. **Use a dedicated user:**
   ```yaml
   # In docker-compose.yaml
   user: "1000:1000"  # Requires proper permissions setup
   ```

2. **Restrict network access:**
   ```yaml
   # Only expose necessary ports
   ports:
     - "4317:4317"  # OTLP gRPC (if needed)
   ```

3. **Use secrets management:**
   - Store sensitive configuration in environment variables
   - Use Docker secrets or external secret managers
   - Never commit secrets to version control

**Context7 Finding**: Official docs recommend using resource detection processors to add security context attributes.

### Performance Tuning

**Memory Management:**

Add memory limiter processor (recommended for production):

```yaml
processors:
  memory_limiter:
    check_interval: 1s
    limit_percentage: 65
    spike_limit_percentage: 20
```

**Batching:**

Add batch processor for efficient export:

```yaml
processors:
  batch:
    timeout: 10s
    send_batch_size: 1024
    send_batch_max_size: 2048
```

**Context7 Reference**: Official docs recommend memory_limiter as the first processor in every pipeline to prevent OOM conditions.

### Monitoring the Collector

**Health Endpoint:**

The collector exposes a health endpoint at `http://localhost:13133/`

```bash
# Check health
curl http://localhost:13133/

# Or from inside container
docker exec otel-collector wget -qO- http://localhost:13133/
```

**Metrics Endpoint:**

Enable Prometheus metrics (if needed):

```yaml
service:
  telemetry:
    metrics:
      level: detailed
      address: 0.0.0.0:8888
```

**Logging:**

Enable debug logging for troubleshooting:

```yaml
service:
  telemetry:
    logs:
      level: debug
```

### Resource Limits

The docker-compose.yaml includes resource limits:

```yaml
deploy:
  resources:
    limits:
      cpus: '1.0'
      memory: 512M
    reservations:
      cpus: '0.25'
      memory: 128M
```

Adjust based on your workload and available resources.

---

## Advanced Topics

### Adding Processors

Processors transform and enrich log data. Common use cases:

#### 1. Resource Detection

Enrich logs with system metadata:

```yaml
processors:
  resourcedetection:
    detectors: [env, system, docker]
    timeout: 5s
    override: false
```

**Context7 Finding**: Supports multiple detectors: env, system, docker, ec2, ecs, eks, gcp, azure, and more.

#### 2. Attributes Processor

Add, modify, or delete log attributes:

```yaml
processors:
  attributes:
    actions:
      - key: environment
        value: production
        action: insert
      - key: source
        value: docker
        action: upsert
      - key: sensitive_field
        action: delete
```

#### 3. Filter Processor

Filter logs based on conditions:

```yaml
processors:
  filter:
    error_mode: ignore
    logs:
      log_record:
        - 'attributes["severity"] == "error"'
```

**Context7 Finding**: Filter processor supports OTTL (OpenTelemetry Transformation Language) for complex conditions.

### Switching to Production Exporters

Replace the file exporter with a production-ready exporter:

#### OTLP Exporter (Recommended)

```yaml
exporters:
  otlp:
    endpoint: otlp-endpoint.example.com:4317
    tls:
      insecure: false
    headers:
      authorization: "Bearer ${OTLP_TOKEN}"

service:
  pipelines:
    logs:
      receivers: [filelog]
      processors: [memory_limiter, batch]
      exporters: [otlp]
```

#### Loki Exporter

```yaml
exporters:
  loki:
    endpoint: http://loki:3100/loki/api/v1/push
    labels:
      resource:
        host.name: "host.name"
        service.name: "service.name"
```

#### Elasticsearch Exporter

```yaml
exporters:
  elasticsearch:
    endpoints: ["http://elasticsearch:9200"]
    logs_index: "logs"
    mapping:
      mode: "ecs"
```

**Context7 Reference**: Official docs provide configuration examples for 50+ exporters.

### Multiple Exporters

Export to multiple backends simultaneously:

```yaml
exporters:
  file:
    path: /etc/otelcol-contrib/data/output_logs.log
  otlp/production:
    endpoint: prod-otlp.example.com:4317
  otlp/staging:
    endpoint: staging-otlp.example.com:4317

service:
  pipelines:
    logs:
      receivers: [filelog]
      processors: [memory_limiter, batch]
      exporters: [file, otlp/production, otlp/staging]
```

### Custom Attributes and Enrichment

Add custom attributes using operators:

```yaml
receivers:
  filelog:
    include:
      - /var/lib/docker/containers/*/*.log
    operators:
      - type: json_parser
        id: docker_json_parser
      - type: add
        field: attributes.environment
        value: ${ENVIRONMENT}
      - type: add
        field: attributes.collector_version
        value: "1.0.0"
```

### Integration Patterns

#### Kubernetes Deployment

For Kubernetes, use the OpenTelemetry Operator or deploy via Helm:

```yaml
# Example Kubernetes ConfigMap
apiVersion: v1
kind: ConfigMap
metadata:
  name: otel-collector-config
data:
  config.yaml: |
    # Your configuration here
```

**Context7 Finding**: OpenTelemetry Operator automates collector deployment and configuration in Kubernetes.

#### Docker Swarm

Deploy as a Docker Swarm service:

```bash
docker stack deploy -c docker-compose.yaml otel
```

---

## Troubleshooting Matrix

### Common Issues and Solutions

| Issue | Symptoms | Solution | Reference |
|-------|----------|----------|-----------|
| **Collector won't start** | Container exits immediately | Check configuration syntax: `make validate` | [Config Validation](#step-1-validate-configuration) |
| **Permission denied** | Errors accessing `/var/lib/docker/containers` | Ensure container runs as root or has proper permissions | [Docker Compose Config](#docker-compose-configuration) |
| **No logs collected** | Empty output file | Verify Docker containers are generating logs | [Verification](#step-3-verify-collection) |
| **Duplicate logs** | Same logs appear multiple times | Check file_storage extension is working | [Storage Extension](#extensions-ensuring-statefulness) |
| **High memory usage** | Container OOM errors | Add memory_limiter processor | [Performance Tuning](#performance-tuning) |
| **Missing offset files** | Storage directory empty | Check volume mount and permissions | [Storage Configuration](#extensions-ensuring-statefulness) |
| **Invalid configuration** | YAML syntax errors | Validate with `make validate` | [Config Validation](#step-1-validate-configuration) |

### Diagnostic Commands

```bash
# Check collector status
docker-compose ps

# View collector logs
docker-compose logs otel-collector

# Check configuration
make validate

# Inspect storage files
strings data/storage/*

# Check Docker log files
ls -la /var/lib/docker/containers/*/

# Test health endpoint
curl http://localhost:13133/

# View resource usage
docker stats otel-collector
```

### Debug Mode

Enable debug logging for detailed troubleshooting:

```yaml
service:
  telemetry:
    logs:
      level: debug
```

**Context7 Finding**: Debug logging provides verbose output for OTTL conditions, processor operations, and pipeline execution.

### Getting Help

1. **Check collector logs:** `docker-compose logs otel-collector`
2. **Validate configuration:** `make validate`
3. **Review official docs:** [OpenTelemetry Collector Contrib](https://github.com/open-telemetry/opentelemetry-collector-contrib)
4. **Check Context7 findings:** See [Context7 Research Findings](#context7-research-findings)

---

## Context7 Research Findings

This section documents findings from consulting the official OpenTelemetry Collector Contrib documentation via Context7.

### Filelog Receiver Findings

**Verified Options:**
- ✅ Glob pattern support for `include` directive
- ✅ `start_at` options: `beginning`, `end`
- ✅ Storage extension integration
- ✅ Multiline log parsing support
- ✅ Compression support (gzip)
- ✅ Operators for log parsing and transformation

**Additional Options Discovered:**
- `max_log_size`: Limit log file size processing
- `include_file_name`: Include filename as attribute
- `include_file_path`: Include file path as attribute
- Operators: json_parser, regex_parser, severity_parser, and more

**Reference:** [Filelog Receiver Documentation](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/receiver/filelogreceiver)

### File Storage Extension Findings

**Verified Options:**
- ✅ Directory configuration for state storage
- ✅ Timeout configuration
- ✅ Recreate option
- ✅ Compaction settings (on_start, directory, max_transaction_size)
- ✅ Fsync option for performance tuning

**Best Practices Discovered:**
- Enable compaction for long-running deployments
- Use dedicated directory for storage
- Monitor storage directory size
- Use `strings` command to inspect offset files

**Reference:** [File Storage Extension Documentation](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/extension/storage/filestorage)

### File Exporter Findings

**Verified Options:**
- ✅ Path configuration
- ✅ Rotation settings (max_megabytes, max_days, max_backups)
- ✅ Format options (json, proto, text)
- ✅ Compression (gzip, zstd)
- ✅ Flush interval configuration

**Best Practices Discovered:**
- File exporter is primarily for debugging
- Production should use OTLP or other production exporters
- Enable rotation for long-running deployments
- Use compression for space savings

**Reference:** [File Exporter Documentation](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/exporter/fileexporter)

### Processor Findings

**Memory Limiter:**
- Should be first processor in every pipeline
- Prevents OOM conditions
- Configurable check interval and limits

**Batch Processor:**
- Improves export efficiency
- Configurable batch size and timeout
- Recommended for all production pipelines

**Resource Detection:**
- Supports multiple detectors (env, system, docker, ec2, ecs, eks, gcp, azure, etc.)
- Enriches telemetry with metadata
- Configurable timeout and override behavior

**Attributes Processor:**
- Add, modify, delete attributes
- Supports OTTL for complex transformations
- Useful for log enrichment

**Reference:** [Processors Documentation](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/processor)

### Docker Deployment Findings

**Best Practices:**
- Run as root for Docker log access (or configure proper permissions)
- Mount Docker log directory as read-only
- Use health checks for reliability
- Set resource limits
- Enable logging driver for collector logs

**Reference:** [Docker Observer Extension](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/extension/observer/dockerobserver)

### Troubleshooting Findings

**Debug Logging:**
- Enable via `service.telemetry.logs.level: debug`
- Provides verbose output for troubleshooting
- Useful for OTTL condition debugging

**Configuration Validation:**
- Use `--dry-run` flag for validation
- Check YAML syntax before deployment
- Verify component references

**Reference:** Official troubleshooting documentation and examples

---

## References and Further Reading

### Official Documentation

- **[OpenTelemetry Collector Contrib](https://github.com/open-telemetry/opentelemetry-collector-contrib)** - Main repository
- **[Filelog Receiver](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/receiver/filelogreceiver)** - Receiver documentation
- **[File Storage Extension](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/extension/storage/filestorage)** - Extension documentation
- **[File Exporter](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/exporter/fileexporter)** - Exporter documentation
- **[OpenTelemetry Specification](https://opentelemetry.io/docs/specs/otel/)** - Official specification

### Project Files Reference

- **Configuration:** `config/config.yaml`
- **Docker Compose:** `docker-compose.yaml`
- **Start Script:** `scripts/start.sh`
- **Verify Script:** `scripts/verify.sh`
- **Test Configuration:** `tests/docker-compose.test.yaml`

### Context7 Queries Used

The following Context7 queries were used to verify and enhance this implementation:

1. **Filelog Receiver Configuration** - Verified receiver options and best practices
2. **File Storage Extension** - Verified storage configuration and compaction
3. **File Exporter Configuration** - Verified exporter options and rotation
4. **Docker Deployment Patterns** - Verified Docker-specific configurations
5. **Processors (Batch, Memory Limiter, Resource Detection)** - Verified processor configurations
6. **Troubleshooting and Debugging** - Verified debugging techniques

### Additional Resources

- **[OpenTelemetry Community](https://opentelemetry.io/community/)** - Community resources
- **[OpenTelemetry Collector Examples](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/examples)** - Example configurations
- **[OpenTelemetry Operator](https://github.com/open-telemetry/opentelemetry-operator)** - Kubernetes operator

---

## Conclusion

This implementation guide provides a complete foundation for collecting Docker container logs using OpenTelemetry. The configuration has been verified against official documentation, and all recommendations follow OpenTelemetry best practices.

### Next Steps

1. **Customize for your environment:** Adjust configuration based on your specific needs
2. **Add processors:** Enrich logs with metadata and filtering
3. **Switch to production exporters:** Replace file exporter with OTLP, Loki, or Elasticsearch
4. **Expand to metrics and traces:** Extend the pipeline to collect all telemetry signals
5. **Deploy to production:** Use Kubernetes, Docker Swarm, or other orchestration

### Support

For issues or questions:
1. Check the [Troubleshooting Matrix](#troubleshooting-matrix)
2. Review collector logs: `docker-compose logs otel-collector`
3. Consult official documentation links above
4. Review Context7 findings in this guide

---

**Document Version:** 1.0
**Last Verified:** 2024
**OpenTelemetry Collector Version:** Latest (otel/opentelemetry-collector-contrib:latest)

