#!/bin/bash
# Clean up all data and containers for a fresh start
# WARNING: This will delete all collected logs, metrics, traces, and state

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "🧹 Cleaning up OpenTelemetry Observability Stack data..."
echo ""

cd "$PROJECT_DIR"

# Confirm before proceeding
read -p "⚠️  This will delete all collected logs, metrics, traces, and state. Continue? (y/N) " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "❌ Cleanup cancelled"
    exit 0
fi

# Stop services
echo "🛑 Stopping services..."
docker-compose down -v 2>/dev/null || true

# Remove data directory contents (but keep the directory structure)
echo "🗑️  Removing data files (logs, metrics, traces)..."
if [ -d "$PROJECT_DIR/data" ]; then
    find "$PROJECT_DIR/data" -mindepth 1 -delete 2>/dev/null || true
    echo "✅ Data directory cleaned"
else
    mkdir -p "$PROJECT_DIR/data/storage"
fi

# Remove Prometheus, Grafana, and Tempo volumes
echo "🗑️  Removing application volumes..."
VOLUMES=$(docker volume ls | grep -E "(prometheus-data|grafana-data|tempo-data)" | awk '{print $2}' || true)
if [ -n "$VOLUMES" ]; then
    echo "$VOLUMES" | xargs docker volume rm 2>/dev/null || true
fi

# Recreate .gitkeep if needed
touch "$PROJECT_DIR/data/storage/.gitkeep" 2>/dev/null || true

# Remove Docker network if it exists
if docker network ls | grep -q "otel-network"; then
    docker network rm otel-network 2>/dev/null || true
    echo "✅ Removed Docker network"
fi

echo ""
echo "✅ Cleanup complete!"
echo "   You can now start fresh with: ./scripts/start.sh"

