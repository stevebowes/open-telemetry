#!/bin/bash
# Test metrics collection by sending OTLP metrics to the collector

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "🧪 Testing metrics collection..."
echo ""

cd "$PROJECT_DIR"

# Check if collector is running
if ! docker-compose ps | grep -q "otel-collector.*Up"; then
    echo "❌ Error: OpenTelemetry Collector is not running"
    echo "   Start it with: ./scripts/start.sh or docker-compose up -d"
    exit 1
fi

# Check if Prometheus is running
if ! docker-compose ps | grep -q "prometheus.*Up"; then
    echo "❌ Error: Prometheus is not running"
    echo "   Start it with: docker-compose up -d"
    exit 1
fi

echo "✅ Services are running"
echo ""

# Generate timestamp
TIMESTAMP=$(date +%s)000000000

# Send test metric
echo "📤 Sending test metric..."
RESPONSE=$(curl -s -w "\n%{http_code}" -X POST http://localhost:4318/v1/metrics \
  -H "Content-Type: application/json" \
  -d "{
    \"resourceMetrics\": [{
      \"resource\": {
        \"attributes\": [{
          \"key\": \"service.name\",
          \"value\": { \"stringValue\": \"test-service\" }
        }]
      },
      \"scopeMetrics\": [{
        \"scope\": {
          \"name\": \"test-script\"
        },
        \"metrics\": [{
          \"name\": \"test_metric\",
          \"description\": \"A test metric from test-metrics.sh\",
          \"unit\": \"1\",
          \"gauge\": {
            \"dataPoints\": [{
              \"timeUnixNano\": \"$TIMESTAMP\",
              \"asDouble\": 42.5
            }]
          }
        }]
      }]
    }]
  }")

HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | sed '$d')

if [ "$HTTP_CODE" = "200" ] || [ "$HTTP_CODE" = "" ]; then
    echo "✅ Metric sent successfully"
else
    echo "❌ Error sending metric (HTTP $HTTP_CODE)"
    echo "   Response: $BODY"
    exit 1
fi

echo ""

# Wait a moment for processing
sleep 2

# Check metrics output file
OUTPUT_METRICS="$PROJECT_DIR/data/output_metrics.log"
if [ -f "$OUTPUT_METRICS" ]; then
    FILE_SIZE=$(wc -l < "$OUTPUT_METRICS" 2>/dev/null || echo "0")
    if [ "$FILE_SIZE" -gt 0 ]; then
        echo "✅ Metrics output file contains data: $OUTPUT_METRICS"
        echo "   Entries: $FILE_SIZE"
        echo ""
        echo "📄 Last 3 lines:"
        tail -n 3 "$OUTPUT_METRICS" | head -n 3
    else
        echo "⚠️  Metrics output file exists but is empty"
    fi
else
    echo "⚠️  Metrics output file not found: $OUTPUT_METRICS"
fi

echo ""

# Check Prometheus (wait a bit more for remote write)
echo "⏳ Waiting for Prometheus to receive metrics..."
sleep 3

# Query Prometheus for the metric
PROM_RESPONSE=$(curl -s "http://localhost:9090/api/v1/query?query=test_metric" 2>/dev/null || echo "")
if echo "$PROM_RESPONSE" | grep -q "test_metric"; then
    echo "✅ Metric found in Prometheus!"
    echo ""
    echo "📊 Query result:"
    echo "$PROM_RESPONSE" | grep -o '"value":\[[^]]*\]' | head -1 || echo "   (check Prometheus UI: http://localhost:9090)"
else
    echo "⚠️  Metric not yet visible in Prometheus (may take a few more seconds)"
    echo "   Check manually: http://localhost:9090"
    echo "   Query: test_metric"
fi

echo ""
echo "💡 Useful commands:"
echo "   View metrics file:    cat $OUTPUT_METRICS"
echo "   Prometheus UI:        http://localhost:9090"
echo "   Grafana UI:          http://localhost:3000 (admin/admin)"
echo "   Query in Prometheus: test_metric"

