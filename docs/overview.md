Practical Guide: Implementing OpenTelemetry for Docker Log Collection

1. Introduction: Standardizing Log Management with OpenTelemetry

In today's complex microservices landscape, a reactive approach to observability is a liability. Engineering teams need a standardized, vendor-agnostic framework to move from fragmented data silos to unified insights. OpenTelemetry provides this strategic advantage, offering an open-source framework and toolkit to standardize the generation, collection, and export of all telemetry data—logs, metrics, and traces. Adopting OpenTelemetry isn't just about collecting data; it's a strategic investment in operational control and a foundational component of modern observability practice.


This guide will dissect the collector's core components before walking you through a step-by-step implementation for collecting Docker container logs.

2. Anatomy of an OpenTelemetry Collector Configuration

The collector's entire behavior is defined within a single YAML file, config.yaml. Mastering its architecture is key to harnessing its power. The configuration is built upon four primary components—Receivers, Processors, Exporters, and Extensions—which are orchestrated into functional data flows by the Service pipeline.

2.1 Receivers: The Ingestion Point

Receivers ingest telemetry data into the collector. They can operate on a push model (listening for incoming data) or a pull model (actively fetching data from a source). For this guide, we will focus on the filelog receiver, which actively polls and reads logs from specified files on disk.

Choosing the filelog receiver is a pragmatic first step. It hooks directly into the de facto standard for containerized logging on most hosts, giving you immediate visibility without needing to modify your applications.

2.2 Processors: Transforming and Enriching Data

Processors are optional components that manipulate data as it flows through the pipeline. They can filter, batch, or enrich telemetry by adding, removing, or transforming fields. To maintain a clear focus on the fundamental setup, this guide will not implement a processor, but they are powerful tools for advanced use cases.

2.3 Exporters: The Egress Point

Exporters send processed telemetry data to one or more backends. These destinations can range from storage solutions like Elasticsearch and cloud storage buckets to third-party platforms like Datadog or even another OpenTelemetry collector. To simplify setup and verification, this guide will use the file exporter.

While purely for local validation, mastering the file exporter is a crucial debugging skill. It lets you isolate and verify the entire collection and processing pipeline before ever dealing with the complexities of network endpoints, authentication, or backend-specific formatting.

2.4 Extensions: Extending Collector Capabilities

Extensions provide auxiliary capabilities to the collector that are not directly part of a data pipeline. A critical example is the file_storage extension, which persists file offsets—markers indicating the last read position in a log file. This is vital for data integrity, as it allows the collector to resume reading precisely where it left off after a restart, preventing log duplication or data loss.

2.5 Service & Pipelines: Activating the Flow

The service section is the central nervous system of the collector, orchestrating how components are wired together. It uses pipelines to define a complete data flow for a specific signal (logs, metrics, or traces) by connecting receivers, optional processors, and exporters into a functional data path.

With this conceptual framework in place, we will now build a functional config.yaml file step-by-step.

3. Step-by-Step Guide to Building config.yaml

This section provides a hands-on walkthrough for constructing the config.yaml file from the ground up. We will define each configuration block section by section, explaining its purpose and syntax to create a complete and functional pipeline for collecting Docker container logs.

3.1. Defining the Receiver: Reading Docker Logs

First, we define the receivers section to specify how the collector will ingest data. We will use the filelog receiver to read logs directly from Docker's container log files.

receivers:
  filelog:
    include:
      - /var/lib/docker/containers/*/*.log
    start_at: end


* include: This directive uses a file glob pattern (/var/lib/docker/containers/*/*.log) to target all .log files within the container-specific subdirectories of Docker's default data directory.
* start_at: Setting this to end instructs the receiver to only process new log entries written after the collector starts, preventing the ingestion of historical logs from every container on startup.

3.2. Defining the Extension: Ensuring Statefulness

To prevent data loss or duplication across restarts, we need a stateful receiver. Here, we define the file_storage extension to persist the file read offsets.

extensions:
  file_storage:
    directory: /etc/otelcol-contrib/data/storage


The directory setting specifies a path inside the collector container where file offset data will be stored. This ensures that if the collector restarts, it can read this state and resume logging from the correct position.

3.3. Linking the Extension to the Receiver

With the extension defined, we must explicitly link it to our filelog receiver by adding a storage field to its configuration.

receivers:
  filelog:
    include:
      - /var/lib/docker/containers/*/*.log
    start_at: end
    storage: file_storage


The storage: file_storage directive tells the filelog receiver to use the capabilities of the extension named file_storage to manage its state.

3.4. Defining the Exporter: Outputting Logs for Verification

Next, we define where to send the collected logs. For initial setup and testing, the file exporter writes the output to a local file, making it easy to verify the pipeline.

exporters:
  file:
    path: /etc/otelcol-contrib/data/output_logs.log


This configuration defines a file exporter and uses the path directive to specify the location inside the container where collected logs will be written. We place it within the /data subdirectory to ensure it's persisted to our host via a volume mount.

3.5. Activating the Pipeline in the Service Section

With all components defined, the final step is to enable them and connect them in a pipeline within the service section.

service:
  extensions: [file_storage]
  pipelines:
    logs:
      receivers: [filelog]
      exporters: [file]


* extensions: This array explicitly enables the file_storage extension, making it active and available to other components.
* pipelines: We define a pipeline for the logs signal. The receivers array ([filelog]) and exporters array ([file]) connect our components to create a complete data path from Docker log files to our output file.

3.6. The Complete config.yaml

Here is the final, assembled config.yaml file. This complete configuration is ready for deployment.

receivers:
  filelog:
    include:
      - /var/lib/docker/containers/*/*.log
    start_at: end
    storage: file_storage

extensions:
  file_storage:
    directory: /etc/otelcol-contrib/data/storage

exporters:
  file:
    path: /etc/otelcol-contrib/data/output_logs.log

service:
  extensions: [file_storage]
  pipelines:
    logs:
      receivers: [filelog]
      exporters: [file]


Now that our configuration is complete, we will run the collector in a containerized environment using Docker Compose.

4. Deployment and Verification with Docker Compose

With the config.yaml file ready, we will use Docker Compose to run the OpenTelemetry Collector as a container. This section covers crafting the docker-compose.yaml file, launching the service, addressing common startup issues, and verifying that logs are being collected successfully.

4.1. Crafting the docker-compose.yaml File

This docker-compose.yaml defines the OpenTelemetry Collector service and mounts the necessary volumes to connect it to our local configuration, persistent state directory, and the host's Docker logs.

services:
  otel-collector:
    image: otel/opentelemetry-collector-contrib:latest
    volumes:
      - ./config.yaml:/etc/otelcol-contrib/config.yaml
      - ./data:/etc/otelcol-contrib/data
      - /var/lib/docker/containers:/var/lib/docker/containers:ro


The volumes section is critical for the collector's function:

* Configuration (./config.yaml:...): Mounts our local config.yaml file into the container at the expected location, allowing the collector to load our custom pipeline configuration.
* State Persistence (./data:...): Mounts a local directory named data into the container. This directory will persist critical data on the host machine, including the file offsets managed by the file_storage extension and, with our configuration, the output logs from the file exporter, ensuring both state and test output survive container restarts.
* Log Access (/var/lib/docker/containers:...): Grants the collector container read-only (:ro) access to the host machine's Docker container log directory, enabling the filelog receiver to read the log files.

4.2. Launching the Collector and Troubleshooting

To launch the collector, navigate to the directory containing your configuration files and run the following command:

docker-compose up


If the container exits immediately, check the logs for errors.

Error	Explanation & Solution
Invalid Configuration	The container will exit immediately if the config.yaml has a syntax error or logical inconsistency (e.g., referencing an undefined component). Solution: Check the container logs (docker-compose logs otel-collector) for specific error messages, such as a missing exporter in the pipeline definition, and correct your config.yaml.
Permission Denied	The collector process inside the container needs read access to /var/lib/docker/containers on the host. If it cannot access these files, it will log a "permission denied" error. Solution: For testing, the simplest fix is to run the container as the root user by adding user: root to the otel-collector service definition in your docker-compose.yaml.

4.3. Verifying Log Collection

Once the collector is running, confirm it is working by checking for two key artifacts on your local machine:

1. The Offset File: Look inside the local ./data/storage directory. The file you find there is created by the file_storage extension and confirms that the collector is successfully persisting its read state.
2. The Output Log File: Open the ./data/output_logs.log file to see the collected logs.

Log entries will be structured according to the OpenTelemetry log data model, with the original log message nested inside the body field of a JSON object.

Sample Log Output:

{
  "resourceLogs": [
    {
      "scopeLogs": [
        {
          "scope": {},
          "logRecords": [
            {
              "timeUnixNano": "1698822000000000000",
              "observedTimeUnixNano": "1698822000000000000",
              "body": {
                "stringValue": "172.19.0.1 - - [01/Nov/2023:07:00:00 +0000] \"GET / HTTP/1.1\" 200 615 \"-\" \"Mozilla/5.0...\""
              },
              "attributes": [
                {
                  "key": "log.file.path",
                  "value": {
                    "stringValue": "/var/lib/docker/containers/container_id/container_id-json.log"
                  }
                }
              ],
              "traceId": "",
              "spanId": ""
            }
          ]
        }
      ]
    }
  ]
}


4.4. Generating and Observing Live Logs

To test the pipeline with live data, start a new Nginx container to generate logs.

1. Run a log-generating container:
   ```bash
   docker run -d --name test-nginx -p 80:80 nginx
   ```
2. Generate traffic: Open a web browser and navigate to http://localhost. Refresh the page several times to generate access log entries in the Nginx container.
3. Observe the output: As you generate traffic, monitor your ./data/output_logs.log file. You will see the new Nginx access logs appear in near-real-time, confirming that your collection pipeline is fully operational.

5. Conclusion and Next Steps

You've built more than just a log collector; you've established a decoupled, scalable, and future-proof telemetry pipeline. This foundation puts your engineering team—not vendors—in control of your observability data, enabling you to adapt and innovate without being locked into a single ecosystem.

From here, you can explore the more advanced capabilities of the OpenTelemetry Collector:

* Integrate a Production Backend: Swap the file exporter for a production-ready alternative to send logs to a centralized platform like Loki or Elasticsearch.
* Enrich Logs with Processors: Investigate processors to add valuable metadata to your logs, such as Kubernetes pod labels or host information, to provide richer context for analysis.
* Expand to Other Signals: Extend your configuration to collect metrics (e.g., from Prometheus) and traces (e.g., via OTLP) to build a truly unified observability pipeline.
