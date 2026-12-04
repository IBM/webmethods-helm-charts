# API Gateway with Kubernetes Gateway API

This example demonstrates how to configure API Gateway deployment using the [Kubernetes Gateway API](https://gateway-api.sigs.k8s.io/) (`Gateway` and `HTTPRoute` resources) for UI, Runtime, and Admin endpoints.

## Prerequisites

- A Kubernetes cluster with Gateway API CRDs installed:
  ```shell
  kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.2.0/standard-install.yaml
  ```
- A Gateway API controller (such as [Envoy Gateway](https://gateway.envoyproxy.io/), [Istio](https://istio.io/), [Cilium](https://cilium.io/), or [Contour](https://projectcontour.io/)) running in your cluster.

## How It Works

For each enabled endpoint in `gateways` (`ui`, `rt`, `admin`):
1. **`Gateway`**: Defines network listeners on port 80 (or 443 with TLS) referencing the specified `gateway.className`.
2. **`HTTPRoute`**: Attaches to the corresponding Gateway via `parentRefs` and defines path routing rules pointing to the respective API Gateway service (`<fullname>-ui`, `<fullname>-rt`, `<fullname>-admin`) and target port.

## Values

Reference [`values.yaml`](./values.yaml) in this directory:

```yaml
# Disable standard Ingresses
ingresses:
  ui:
    enabled: false
  rt:
    enabled: false
  admin:
    enabled: false

# Enable Kubernetes Gateway API (Gateway and HTTPRoute resources)
gateways:
  ui:
    enabled: true
    hosts:
      - host: ""
        paths:
          - path: /
            pathType: PathPrefix
  rt:
    enabled: true
    hosts:
      - host: ""
        paths:
          - path: /gateway
            pathType: PathPrefix
  admin:
    enabled: false

# Global Gateway settings
gateway:
  defaultDomain: my-domain.com
  className: eg
  create: true
  listeners:
    - name: http
      port: 80
      protocol: HTTP
      allowedRoutes:
        namespaces:
          from: Same
```

## Advanced Scenarios

### Using an Existing Gateway

If your Gateway is managed cluster-wide, disable Gateway creation with `gateway.create: false` and specify `gateway.parentRefs`:

```yaml
gateway:
  create: false
  parentRefs:
    - name: shared-gateway
      namespace: gateway-system
      sectionName: http
```

### Gateway with TLS Termination

To enable HTTPS termination on Gateway listeners:

```yaml
gateways:
  rt:
    enabled: true
    tls:
      - secretName: apigw-tls-secret
        hosts:
          - apigw-rt.my-domain.com
    hosts:
      - host: apigw-rt.my-domain.com
        paths:
          - path: /gateway
            pathType: PathPrefix
```

## Install

```shell
helm install apigw webmethods/apigateway \
  -f values.yaml
```
