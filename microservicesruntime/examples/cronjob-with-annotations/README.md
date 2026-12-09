# MSR CronJob with Annotations

This example demonstrates how to configure Kubernetes CronJobs in the Microservices Runtime (MSR) Helm chart with custom metadata annotations on the CronJob resource as well as pod annotations on the scheduled Pod template.

## Use Cases

- **CronJob Metadata Annotations**: Annotate the CronJob resource with descriptions, operational runbooks, alerting metadata, or owner tags (`app.kubernetes.io/managed-by`).
- **Pod Template Annotations**: Annotate the scheduled Pod template with service mesh directives (e.g., `sidecar.istio.io/inject: "false"`), log exclusions (`fluentbit.io/exclude: "true"`), or metrics flags (`prometheus.io/scrape: "false"`).
- **Scheduling & Limits**: Configure cron schedule expressions, `timeZone`, `successfulJobsHistoryLimit`, and `failedJobsHistoryLimit`.

## Values

Reference [`values.yaml`](./values.yaml) in this directory:

```yaml
jobs:
  - name: scheduled-cleanup
    schedule: "0 2 * * *"
    timeZone: "Europe/Berlin"
    successfulJobsHistoryLimit: 3
    failedJobsHistoryLimit: 1
    annotations:
      # CronJob-level metadata annotations
      description: "Nightly housekeeping and log cleanup job for MSR"
      app.kubernetes.io/managed-by: "{{ .Release.Service }}"
    podAnnotations:
      # Pod-level metadata annotations
      sidecar.istio.io/inject: "false"
      fluentbit.io/exclude: "true"
      prometheus.io/scrape: "false"
    image:
      repository: curlimages/curl
      tag: latest
    imagePullPolicy: IfNotPresent
    restartPolicy: Never
    command: ["/bin/sh"]
    args:
      - -c
      - >-
          echo "Starting scheduled maintenance for [${DEPLOYMENT}] ...";
          curl -sf http://${DEPLOYMENT}:5555/health/ping || echo "Warning: ping endpoint unreachable";
          echo "Maintenance finished."
```

## Generated Resources

When rendered with Helm, this configuration produces a `batch/v1` `CronJob`:

- **CronJob Metadata**:
  ```yaml
  apiVersion: batch/v1
  kind: CronJob
  metadata:
    name: <release>-microservicesruntime-scheduled-cleanup
    annotations:
      description: "Nightly housekeeping and log cleanup job for MSR"
      app.kubernetes.io/managed-by: "Helm"
  ```
- **Pod Template Metadata**:
  ```yaml
  spec:
    schedule: "0 2 * * *"
    timeZone: "Europe/Berlin"
    successfulJobsHistoryLimit: 3
    failedJobsHistoryLimit: 1
    jobTemplate:
      spec:
        template:
          metadata:
            annotations:
              fluentbit.io/exclude: "true"
              prometheus.io/scrape: "false"
              sidecar.istio.io/inject: "false"
  ```

## Install

```shell
helm install wm-msr webmethods/microservicesruntime \
  -f values.yaml
```
