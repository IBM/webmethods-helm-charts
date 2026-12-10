# MSR Configuration via Structured YAML Properties

This example demonstrates how to configure webMethods Microservices Runtime (MSR) `application.properties` using a structured, hierarchical YAML map under `microservicesruntime.properties` instead of writing raw multiline text in `propertiesFile.content`.

## Why Structured Properties?

- **Clean YAML Structure**: Group related settings hierarchically (e.g., `settings.watt.server.*`, `messaging.IS_UM_CONNECTION.*`).
- **Helm Value Overrides**: Easily override individual properties via Helm CLI `--set` (e.g. `--set microservicesruntime.properties.settings.watt.server.threadPool=1000`) or in environment-specific value files without copying the entire properties block.
- **Template Support**: Dynamic expressions like `{{ include "common.names.fullname" . }}` and environment variable references like `$env{ADMIN_PASSWORD}` are automatically evaluated.
- **Automatic Flattening**: The Helm chart automatically converts nested YAML dictionaries into Java dot-notation properties (`key.subKey=value`) inside the generated ConfigMap.

## Values

Reference [`values.yaml`](./values.yaml) in this directory:

```yaml
microservicesruntime:
  properties:
    user:
      Administrator:
        password: "$env{ADMIN_PASSWORD}"

    settings:
      watt:
        net:
          localhost: '{{ include "common.names.fullname" . }}'
          default:
            accept: json
            content-type: json
        server:
          threadPool: 750
          saveConfigFiles: false
          pipeline:
            processor: false
          http:
            returnException: messageOnly
          scheduler:
            logical:
              hostname: '{{ include "common.names.fullname" . }}'
          audit:
            logFilesToKeep: 1
          serverlogFilesToKeep: 1
          stats:
            logFilesToKeep: 1

    statisticsdatacollector:
      monitorConfig:
        enabled: false

    messaging:
      IS_UM_CONNECTION:
        enabled: true
        type: UM
        default: true
        enableRequestReply: false
        useCSQ: false
        url: "nsp://wm-realm-um:9000"

    jms:
      DEFAULT_IS_JMS_CONNECTION:
        enabled: true
        csqSize: 0
```

## Generated ConfigMap Output

When deployed, the chart converts the YAML structure into `application.properties` in the ConfigMap:

```properties
jms.DEFAULT_IS_JMS_CONNECTION.csqSize=0
jms.DEFAULT_IS_JMS_CONNECTION.enabled=true
messaging.IS_UM_CONNECTION.default=true
messaging.IS_UM_CONNECTION.enableRequestReply=false
messaging.IS_UM_CONNECTION.enabled=true
messaging.IS_UM_CONNECTION.type=UM
messaging.IS_UM_CONNECTION.url=nsp://wm-realm-um:9000
messaging.IS_UM_CONNECTION.useCSQ=false
settings.watt.net.default.accept=json
settings.watt.net.default.content-type=json
settings.watt.net.localhost=wm-msr-microservicesruntime
settings.watt.server.audit.logFilesToKeep=1
settings.watt.server.http.returnException=messageOnly
settings.watt.server.pipeline.processor=false
settings.watt.server.saveConfigFiles=false
settings.watt.server.scheduler.logical.hostname=wm-msr-microservicesruntime
settings.watt.server.serverlogFilesToKeep=1
settings.watt.server.stats.logFilesToKeep=1
settings.watt.server.threadPool=750
statisticsdatacollector.monitorConfig.enabled=false
user.Administrator.password=$env{ADMIN_PASSWORD}
```

## Install

```shell
helm install wm-msr webmethods/microservicesruntime \
  -f values.yaml
```
