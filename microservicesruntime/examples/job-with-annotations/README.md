# MSR Job with Annotations

This example demonstrates how to configure Kubernetes Jobs in the Microservices Runtime (MSR) Helm chart with custom metadata annotations on the Job resource as well as pod annotations on the underlying Pod template.

## Use Cases

- **Helm Hooks**: Annotate the Job with `helm.sh/hook`, `helm.sh/hook-weight`, and `helm.sh/hook-delete-policy` to trigger post-installation or post-upgrade health checks and database tasks.
- **Pod Annotations**: Annotate the Job Pod template with sidecar control flags (e.g., HashiCorp Vault agent injection `vault.hashicorp.com/agent-inject`, Linkerd mesh bypass `linkerd.io/inject`, Prometheus scraping flags, or custom audit tags).
- **Templating in Annotations**: Both `annotations` and `podAnnotations` support Helm/Go template expressions (e.g., `{{ include "common.names.fullname" . }}` or `{{ .Release.Name }}`).

## Values

Reference [`values.yaml`](./values.yaml) in this directory:

```yaml
jobs:
  - name: post-deployment-check
    annotations:
      # Job-level metadata annotations
      helm.sh/hook: post-install,post-upgrade
      helm.sh/hook-weight: "1"
      helm.sh/hook-delete-policy: hook-succeeded
    podAnnotations:
      # Pod-level metadata annotations
      vault.hashicorp.com/agent-inject: "true"
      vault.hashicorp.com/role: "{{ include \"common.names.fullname\" . }}-job"
      linkerd.io/inject: "disabled"
    image:
      repository: curlimages/curl
      tag: latest
    imagePullPolicy: IfNotPresent
    restartPolicy: Never
    command: ["/bin/sh"]
    args:
      - -c
      - >-
          echo "Checking health for [${DEPLOYMENT}] ...";
          curl -sf http://${DEPLOYMENT}:5555/health/liveness || exit 1;
          echo "Health check succeeded."
```

## Generated Resources

When rendered with Helm, this configuration produces a `batch/v1` `Job`:

- **Job Metadata**:
  ```yaml
  apiVersion: batch/v1
  kind: Job
  metadata:
    name: <release>-microservicesruntime-post-deployment-check
    annotations:
      helm.sh/hook: post-install,post-upgrade
      helm.sh/hook-delete-policy: hook-succeeded
      helm.sh/hook-weight: "1"
  ```
- **Pod Template Metadata**:
  ```yaml
  spec:
    template:
      metadata:
        annotations:
          linkerd.io/inject: "disabled"
          vault.hashicorp.com/agent-inject: "true"
          vault.hashicorp.com/role: "<release>-microservicesruntime-job"
  ```

## Install

```shell
helm install wm-msr webmethods/microservicesruntime \
  -f values.yaml
```
