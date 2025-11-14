#!/bin/bash
# Start OpenTelemetry Collector
# Validates configuration, starts services, and shows initial logs

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "🚀 Starting OpenTelemetry Collector..."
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
if docker-compose ps | grep -q "otel-collector.*Up"; then
    echo "✅ OpenTelemetry Collector is running"
    echo ""
    echo "📊 Container status:"
    docker-compose ps
    echo ""
    echo "📝 Recent logs (last 20 lines):"
    docker-compose logs --tail=20 otel-collector
    echo ""
    echo "💡 Useful commands:"
    echo "   View logs:        docker-compose logs -f otel-collector"
    echo "   Stop services:   docker-compose down"
    echo "   Verify logs:     ./scripts/verify.sh"
else
    echo "❌ Error: OpenTelemetry Collector failed to start"
    echo ""
    echo "📝 Error logs:"
    docker-compose logs otel-collector
    exit 1
fi

