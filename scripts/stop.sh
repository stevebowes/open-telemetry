#!/bin/bash
# Stop OpenTelemetry observability stack gracefully

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "🛑 Stopping OpenTelemetry Observability Stack..."
echo ""

cd "$PROJECT_DIR"

# Stop services gracefully
docker-compose down

# Check if services are stopped
if ! docker-compose ps | grep -q "otel-collector\|prometheus\|grafana\|tempo"; then
    echo "✅ All services stopped successfully"
else
    echo "⚠️  Warning: Some containers may still be running"
    docker-compose ps
fi

