#!/bin/bash
# Start OpenTelemetry Collector and observability stack
# Validates configuration, starts services (collector, Prometheus, Grafana, Tempo), and shows initial logs

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "🚀 Starting OpenTelemetry Observability Stack..."
echo ""

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo "❌ Error: Docker is not running. Please start Docker and try again."
    exit 1
fi

# Validate configuration file exists
if [ ! -f "$PROJECT_DIR/config/config.yaml" ]; then
    echo "❌ Error: Configuration file not found at $PROJECT_DIR/config/config.yaml"
    exit 1
fi

# Optional: Validate config syntax (requires docker)
echo "📋 Validating configuration..."
if docker run --rm \
    -v "$PROJECT_DIR/config:/config:ro" \
    otel/opentelemetry-collector-contrib:latest \
    --config /config/config.yaml --dry-run > /dev/null 2>&1; then
    echo "✅ Configuration is valid"
else
    echo "⚠️  Warning: Configuration validation failed (this may be expected if collector image is not available)"
fi

# Create data directory if it doesn't exist
mkdir -p "$PROJECT_DIR/data/storage"

# Start services
echo ""
echo "🐳 Starting Docker Compose services..."
cd "$PROJECT_DIR"
docker-compose up -d

# Wait a moment for services to start
sleep 2

# Check service status
echo "📊 Container status:"
docker-compose ps
echo ""

# Check each service
SERVICES_RUNNING=true

if docker-compose ps | grep -q "otel-collector.*Up"; then
    echo "✅ OpenTelemetry Collector is running"
else
    echo "❌ OpenTelemetry Collector failed to start"
    SERVICES_RUNNING=false
fi

if docker-compose ps | grep -q "prometheus.*Up"; then
    echo "✅ Prometheus is running (http://localhost:9090)"
else
    echo "⚠️  Prometheus is not running"
fi

if docker-compose ps | grep -q "grafana.*Up"; then
    echo "✅ Grafana is running (http://localhost:3000 - admin/admin)"
else
    echo "⚠️  Grafana is not running"
fi

if docker-compose ps | grep -q "tempo.*Up"; then
    echo "✅ Tempo is running (http://localhost:3200)"
else
    echo "⚠️  Tempo is not running"
fi

echo ""
echo "📝 Recent collector logs (last 20 lines):"
docker-compose logs --tail=20 otel-collector
echo ""
echo "💡 Useful commands:"
echo "   View logs:           docker-compose logs -f otel-collector"
echo "   Stop services:      docker-compose down"
echo "   Verify collection:  ./scripts/verify.sh"
echo "   Test metrics:       ./scripts/test-metrics.sh"
echo "   Prometheus UI:      http://localhost:9090"
echo "   Grafana UI:         http://localhost:3000 (admin/admin)"
echo ""

if [ "$SERVICES_RUNNING" = false ]; then
    echo "❌ Error: Some services failed to start"
    echo ""
    echo "📝 Error logs:"
    docker-compose logs otel-collector
    exit 1
fi

