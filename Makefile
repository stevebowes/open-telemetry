# OpenTelemetry Docker Log Collection - Makefile
# Provides convenient commands for managing the collector

.PHONY: help up down start stop restart logs verify clean validate test

# Default target
help:
	@echo "OpenTelemetry Docker Log Collection - Available Commands:"
	@echo ""
	@echo "  make up          - Start the collector (docker-compose up -d)"
	@echo "  make down        - Stop the collector (docker-compose down)"
	@echo "  make start       - Start using start.sh script (with validation)"
	@echo "  make stop        - Stop using stop.sh script"
	@echo "  make restart     - Restart the collector"
	@echo "  make logs        - View collector logs (follow mode)"
	@echo "  make verify      - Verify log collection is working"
	@echo "  make clean       - Clean up all data and containers"
	@echo "  make validate    - Validate configuration file"
	@echo "  make test        - Run test configuration"
	@echo ""

# Start services
up:
	docker-compose up -d

# Stop services
down:
	docker-compose down

# Start using script (includes validation)
start:
	./scripts/start.sh

# Stop using script
stop:
	./scripts/stop.sh

# Restart services
restart: down up

# View logs
logs:
	docker-compose logs -f otel-collector

# Verify collection
verify:
	./scripts/verify.sh

# Clean up everything
clean:
	./scripts/cleanup.sh

# Validate configuration
validate:
	@echo "Validating configuration..."
	docker run --rm \
		-v $(PWD)/config:/config:ro \
		otel/opentelemetry-collector-contrib:latest \
		--config /config/config.yaml --dry-run

# Run test configuration
test:
	@echo "Starting test environment..."
	cd tests && docker-compose -f docker-compose.test.yaml up

# Status check
status:
	@docker-compose ps

