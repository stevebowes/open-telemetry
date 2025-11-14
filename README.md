# OpenTelemetry Docker Log Collection



## 🚀 Quick Start

### Prerequisites

- Docker and Docker Compose installed
- Access to `/var/lib/docker/containers` (typically requires root or Docker group membership)
- Basic familiarity with YAML and Docker

### Installation

1. **Clone or navigate to this directory:**
   ```bash
   cd opentelemetry-docker-logs
   ```

2. **Start the collector:**
   ```bash
   ./scripts/start.sh
   # or
   make start
   ```

3. **Verify it's working:**
   ```bash
   ./scripts/verify.sh
   # or
   make verify
   ```

4. **View collected logs:**
   ```bash
   cat data/output_logs.log
   ```

## 📁 Project Structure

```
opentelemetry-docker-logs/
├── .vscode/              # VSCode workspace configuration
│   ├── settings.json    # Editor settings and YAML validation
│   ├── extensions.json  # Recommended extensions
│   └── tasks.json       # Quick tasks for common operations
├── config/
│   └── config.yaml      # OpenTelemetry Collector configuration
├── data/
│   └── storage/         # Persistent storage (offsets, output logs)
├── docs/
│   └── IMPLEMENTATION_GUIDE.md  # Comprehensive implementation guide
├── scripts/
│   ├── start.sh         # Start collector with validation
│   ├── stop.sh          # Stop collector gracefully
│   ├── verify.sh         # Verify log collection
│   └── cleanup.sh        # Clean up all data
├── tests/
│   └── docker-compose.test.yaml  # Test configuration
├── docker-compose.yaml   # Main Docker Compose configuration
├── .env.example          # Environment variable template
├── .gitignore           # Git ignore rules
├── Makefile             # Convenient make commands
└── README.md            # This file
```

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Docker Host                               │
│                                                              │
│  ┌──────────────────┐         ┌──────────────────────────┐ │
│  │ Docker Containers│         │ OpenTelemetry Collector  │ │
│  │                  │         │                          │ │
│  │  ┌────────────┐  │         │  ┌────────────────────┐ │ │
│  │  │ Container  │  │         │  │  filelog receiver  │ │ │
│  │  │   Logs     │──┼─────────┼─▶│  (reads log files) │ │ │
│  │  └────────────┘  │         │  └────────────────────┘ │ │
│  │                  │         │           │            │ │
│  └──────────────────┘         │           ▼            │ │
│         │                      │  ┌────────────────────┐ │ │
│         │                      │  │  file_storage      │ │ │
│         │                      │  │  extension         │ │ │
│         │                      │  │  (persists state)  │ │ │
│         │                      │  └────────────────────┘ │ │
│         │                      │           │            │ │
│         │                      │           ▼            │ │
│         │                      │  ┌────────────────────┐ │ │
│         │                      │  │  file exporter     │ │ │
│         │                      │  │  (writes output)   │ │ │
│         │                      │  └────────────────────┘ │ │
│         │                      │           │            │ │
│         │                      └───────────┼────────────┘ │
│         │                                  │              │
│         └──────────────────────────────────┼──────────────┘
│                                            │
│                                            ▼
│                                    ┌───────────────┐
│                                    │ output_logs   │
│                                    │    .log       │
│                                    └───────────────┘
└─────────────────────────────────────────────────────────────┘
```

## 📖 Usage

### Basic Commands

```bash
# Start the collector
make start          # or ./scripts/start.sh

# Stop the collector
make stop           # or ./scripts/stop.sh

# View logs
make logs           # or docker-compose logs -f otel-collector

# Verify collection
make verify         # or ./scripts/verify.sh

# Clean up everything
make clean          # or ./scripts/cleanup.sh

# Validate configuration
make validate
```

### Testing

Run the test configuration with sample log-generating containers:

```bash
cd tests
docker-compose -f docker-compose.test.yaml up
```

### Generating Test Logs

To test the pipeline with live data:

```bash
# Start a test container (with port mapping to expose nginx)
docker run -d --name test-nginx -p 80:80 nginx

# Generate some traffic
curl http://localhost

# Check collected logs
./scripts/verify.sh
cat data/output_logs.log
```

## 🔧 Configuration

The main configuration file is `config/config.yaml`. Key sections:

- **Receivers**: Configure the `filelog` receiver to read Docker logs
- **Extensions**: Enable `file_storage` for stateful log reading
- **Exporters**: Configure the `file` exporter for output
- **Service**: Wire everything together in a pipeline

See `docs/IMPLEMENTATION_GUIDE.md` for detailed configuration documentation.

## 🐛 Troubleshooting

### Collector won't start

1. **Check Docker is running:**
   ```bash
   docker info
   ```

2. **Validate configuration:**
   ```bash
   make validate
   ```

3. **Check logs:**
   ```bash
   docker-compose logs otel-collector
   ```

### No logs being collected

1. **Verify collector is running:**
   ```bash
   docker-compose ps
   ```

2. **Check if Docker containers are generating logs:**
   ```bash
   docker ps
   ls -la /var/lib/docker/containers/
   ```

3. **Verify file permissions:**
   The collector needs read access to `/var/lib/docker/containers`. The docker-compose.yaml runs as root for this purpose.

4. **Check storage directory:**
   ```bash
   ls -la data/storage/
   ```

### Permission denied errors

If you see permission errors, ensure:
- Docker is running
- The collector container has access to `/var/lib/docker/containers`
- The `data/` directory is writable

## 📚 Documentation

- **[Implementation Guide](docs/IMPLEMENTATION_GUIDE.md)** - Comprehensive guide with Context7-verified documentation
- **[OpenTelemetry Collector Contrib](https://github.com/open-telemetry/opentelemetry-collector-contrib)** - Official repository
- **[Filelog Receiver Docs](https://github.com/open-telemetry/opentelemetry-collector-contrib/tree/main/receiver/filelogreceiver)** - Receiver documentation

## 🎯 Next Steps

Once you have basic log collection working:

1. **Add Processors**: Enrich logs with metadata, filter, or batch
2. **Switch to Production Exporter**: Replace file exporter with OTLP, Loki, Elasticsearch, etc.
3. **Add Metrics and Traces**: Extend the pipeline to collect all telemetry signals
4. **Deploy to Production**: Use Kubernetes, Docker Swarm, or other orchestration

See the [Implementation Guide](docs/IMPLEMENTATION_GUIDE.md) for detailed next steps.

## 🤝 Contributing

This is a development environment template. Feel free to:
- Customize configurations for your needs
- Add additional processors or exporters
- Extend the test suite
- Improve documentation

## 📝 License

This project is provided as-is for educational and development purposes.

## 🙏 Acknowledgments

- Built with [OpenTelemetry Collector Contrib](https://github.com/open-telemetry/opentelemetry-collector-contrib)
- Configuration verified against official OpenTelemetry documentation via Context7
- Inspired by the need for standardized, vendor-agnostic observability

