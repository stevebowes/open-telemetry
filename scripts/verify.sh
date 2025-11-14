#!/bin/bash
# Verify that log collection is working
# Checks for offset files and output logs

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "🔍 Verifying OpenTelemetry log collection..."
echo ""

cd "$PROJECT_DIR"

# Check if collector is running
if ! docker-compose ps | grep -q "otel-collector.*Up"; then
    echo "❌ Error: OpenTelemetry Collector is not running"
    echo "   Start it with: ./scripts/start.sh or docker-compose up -d"
    exit 1
fi

echo "✅ Collector is running"
echo ""

# Check for storage directory and offset files
STORAGE_DIR="$PROJECT_DIR/data/storage"
if [ -d "$STORAGE_DIR" ]; then
    OFFSET_FILES=$(find "$STORAGE_DIR" -type f 2>/dev/null | wc -l | tr -d ' ')
    if [ "$OFFSET_FILES" -gt 0 ]; then
        echo "✅ Found $OFFSET_FILES offset file(s) in storage directory"
        echo "   This indicates the collector is tracking log file positions"
    else
        echo "⚠️  No offset files found yet (this is normal if no logs have been processed)"
    fi
else
    echo "⚠️  Storage directory not found: $STORAGE_DIR"
fi

echo ""

# Check for output log file
OUTPUT_LOG="$PROJECT_DIR/data/output_logs.log"
if [ -f "$OUTPUT_LOG" ]; then
    LOG_SIZE=$(wc -l < "$OUTPUT_LOG" 2>/dev/null || echo "0")
    FILE_SIZE=$(du -h "$OUTPUT_LOG" 2>/dev/null | cut -f1)

    if [ "$LOG_SIZE" -gt 0 ]; then
        echo "✅ Output log file exists: $OUTPUT_LOG"
        echo "   Size: $FILE_SIZE"
        echo "   Log entries: $LOG_SIZE"
        echo ""
        echo "📄 Last 5 log entries:"
        tail -n 5 "$OUTPUT_LOG" | head -n 5
        echo ""
        echo "💡 View full log: cat $OUTPUT_LOG"
    else
        echo "⚠️  Output log file exists but is empty"
        echo "   This may be normal if no Docker containers are generating logs"
    fi
else
    echo "⚠️  Output log file not found: $OUTPUT_LOG"
    echo "   This is normal if no logs have been collected yet"
fi

echo ""

# Check collector health
# Try version check first (works in minimal containers)
if docker exec otel-collector /otelcol-contrib --version > /dev/null 2>&1; then
    echo "✅ Collector is running and responsive"
else
    # Fallback: check if container is running
    if docker inspect otel-collector --format='{{.State.Status}}' 2>/dev/null | grep -q "running"; then
        echo "✅ Collector container is running"
    else
        echo "⚠️  Collector may not be running properly"
    fi
fi

echo ""

# Show collector logs (last 10 lines)
echo "📝 Recent collector logs:"
docker-compose logs --tail=10 otel-collector

echo ""
echo "💡 To generate test logs, run a container:"
echo "   docker run -d --name test-nginx -p 80:80 nginx"
echo "   curl http://localhost"
echo "   Then check: ./scripts/verify.sh"

