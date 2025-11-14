

---

# Project Setup Prompt: OpenTelemetry Docker Log Collection Development Environment

You are tasked with creating a complete, production-ready development environment for the OpenTelemetry Docker log collection implementation described in the implementation.md document. Your deliverables include:

1. **Complete folder structure and all necessary files**
2. **An enhanced implementation guide that references the created folders and files**
3. **VSCode workspace configuration for optimal developer experience**

## CRITICAL REQUIREMENT: Context7 MCP Tool Usage

**YOU MUST use the Context7 MCP tool to consult the official OpenTelemetry documentation throughout this entire task.** This is non-negotiable. Before writing any configuration files or documentation sections, you must:

- Query the official OpenTelemetry Collector documentation
- Verify configuration syntax and parameters
- Check for any updates or best practices not mentioned in the source document
- Identify additional relevant features or configurations
- Ensure all technical details are accurate and up-to-date

Use Context7 to search for topics such as:
- OpenTelemetry Collector configuration reference
- Filelog receiver configuration options
- File storage extension best practices
- Docker deployment patterns for OpenTelemetry
- Log pipeline configurations
- Troubleshooting and debugging techniques

## Project Requirements

### Part 1: Development Environment Setup

Create a complete VSCode-ready project with the following structure:

```
opentelemetry-docker-logs/
├── .vscode/
│   ├── settings.json
│   ├── extensions.json
│   └── tasks.json
├── config/
│   └── config.yaml
├── data/
│   ├── storage/
│   └── .gitkeep
├── docs/
│   └── IMPLEMENTATION_GUIDE.md
├── scripts/
│   ├── start.sh
│   ├── stop.sh
│   ├── verify.sh
│   └── cleanup.sh
├── tests/
│   └── docker-compose.test.yaml
├── docker-compose.yaml
├── .gitignore
├── .env.example
├── README.md
└── Makefile
```

### Part 2: File Creation Instructions

For each file you create:

1. **First, use Context7** to verify the technical accuracy of the content
2. **Document your Context7 findings** in comments within the file when relevant
3. **Add enhancements** discovered through the official documentation
4. **Include inline comments** explaining key configurations

### Required Files and Their Content:

#### 1. `config/config.yaml`
- Use Context7 to verify and enhance the OpenTelemetry Collector configuration
- Add inline comments referencing official documentation
- Include any additional recommended configurations from official docs
- Add validation and best practices discovered through Context7

#### 2. `docker-compose.yaml`
- Production-ready compose file with proper resource limits
- Health checks
- Restart policies
- Network configurations
- Environment variable support

#### 3. `.vscode/` Configuration Files
- **settings.json**: YAML validation, Docker extension settings, file associations
- **extensions.json**: Recommended extensions (YAML, Docker, OpenTelemetry)
- **tasks.json**: Quick tasks for starting/stopping services, viewing logs

#### 4. `scripts/` Helper Scripts
- **start.sh**: Validate config, start services, show initial logs
- **stop.sh**: Gracefully stop services
- **verify.sh**: Check that logs are being collected, verify offset files
- **cleanup.sh**: Remove all data and containers for fresh start

#### 5. `README.md`
- Quick start guide
- Prerequisites
- Architecture diagram (ASCII art)
- Troubleshooting section
- Links to relevant sections of the implementation guide

#### 6. `.gitignore`
- Proper exclusions for data/, logs/, and temporary files
- IDE-specific exclusions

#### 7. `.env.example`
- Configurable parameters (log paths, collector image version, etc.)

#### 8. `Makefile`
- Common operations (up, down, logs, verify, clean)
- Integration with scripts

#### 9. `tests/docker-compose.test.yaml`
- Test configuration with sample log-generating containers
- Use Context7 to find recommended testing approaches

### Part 3: Enhanced Implementation Guide

Create `docs/IMPLEMENTATION_GUIDE.md` with the following sections:

1. **Introduction** (enhanced with Context7 findings)
   - Include latest OpenTelemetry ecosystem context
   - Add current best practices from official docs

2. **Prerequisites and Environment Setup**
   - Detailed system requirements
   - Installation verification steps
   - Reference to folder structure you created

3. **Configuration Deep Dive**
   - Each section should reference the actual files in `config/`
   - Use Context7 to add advanced configuration options
   - Include troubleshooting for each component

4. **Step-by-Step Setup Process**
   - Reference scripts in `scripts/` folder
   - Use Makefile commands
   - Include verification checkpoints

5. **Testing and Verification**
   - Reference `tests/` directory
   - Use the verify.sh script
   - Show expected outputs

6. **Production Considerations**
   - Security hardening (from official docs)
   - Performance tuning (from Context7 research)
   - Monitoring the collector itself

7. **Advanced Topics**
   - Additional processors (researched via Context7)
   - Multiple exporters
   - Custom attributes and enrichment
   - Integration patterns

8. **Troubleshooting Matrix**
   - Common issues with solutions
   - Reference to logs and diagnostic commands
   - Links to official documentation sections

9. **References and Further Reading**
   - Official OpenTelemetry documentation links
   - Cite specific Context7 queries and findings

## Execution Instructions

1. **Start by using Context7** to fetch the latest OpenTelemetry Collector documentation overview
2. **Create each file systematically**, consulting Context7 before writing technical content
3. **Document your Context7 queries** - include a section in the implementation guide showing what you researched
4. **Test configurations mentally** for logical consistency
5. **Cross-reference** all files (e.g., docker-compose should reference config.yaml location)
6. **Add value** - don't just replicate the source document; enhance it with official documentation findings

## Deliverable Format

Create all files in the proper directory structure. For each file:
- Add a header comment indicating last verified date with official docs
- Include links to relevant official documentation sections
- Use clear, professional documentation style
- Ensure all paths are consistent across files

## Quality Checklist

Before finalizing, verify:
- ✅ Context7 was used to validate all technical details
- ✅ All file paths are consistent across the project
- ✅ Scripts have proper error handling and user feedback
- ✅ Documentation references actual files in the project
- ✅ Configuration includes best practices from official docs
- ✅ Enhanced content beyond the source document is present
- ✅ Troubleshooting section covers real-world scenarios

## Begin Implementation

Start by using Context7 to fetch and review the latest OpenTelemetry Collector documentation, then systematically create each file with thorough inline documentation. Remember: consulting official documentation via Context7 is mandatory for every technical decision.
