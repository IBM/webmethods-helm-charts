# My webMethods Server with Kubernetes Gateway API

This example demonstrates how to configure My webMethods Server (MWS) deployment using the [Kubernetes Gateway API](https://gateway-api.sigs.k8s.io/) (`Gateway` and `HTTPRoute` resources).

## Prerequisites

- A Kubernetes cluster with Gateway API CRDs installed:
  ```shell
  kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.2.0/standard-install.yaml
  ```
- A Gateway API controller (such as [Envoy Gateway](https://gateway.envoyproxy.io/), [Istio](https://istio.io/), [Cilium](https://cilium.io/), or [Contour](https://projectcontour.io/)) running in your cluster.

## How It Works

The chart creates:
1. **`Gateway`**: Defines network listeners on port 80 (or 443 with TLS) referencing `gateway.className`.
2. **`HTTPRoute`**: Attaches to the Gateway via `parentRefs` and defines routing rules mapping paths to the MWS service and port 8585.

## Values

Reference [`values.yaml`](./values.yaml) in this directory:

```yaml
ingress:
  enabled: false

gateway:
  enabled: true
  defaultHostname: mws.mydomain.com
  className: eg
  listeners:
    - name: http
      port: 80
      protocol: HTTP
      allowedRoutes:
        namespaces:
          from: Same
  hosts:
    - host: ""
      paths:
        - path: /
          pathType: PathPrefix
          port: 8585
```

## Advanced Scenarios

### Using an Existing Gateway

If your Gateway is managed separately, set `gateway.create: false` and specify `gateway.parentRefs`:

```yaml
gateway:
  create: false
  parentRefs:
    - name: shared-gateway
      namespace: gateway-system
      sectionName: http
```

### Gateway with TLS Termination

To configure HTTPS termination on the Gateway:

```yaml
gateway:
  enabled: true
  defaultHostname: mws.mydomain.com
  className: eg
  tls:
    - secretName: mws-tls-secret
      hosts:
        - mws.mydomain.com
  hosts:
    - host: "mws.mydomain.com"
      paths:
        - path: /
          pathType: PathPrefix
          port: 8585
```

## Install

```shell
helm install wm-mws webmethods/mywebmethodsserver \
  -f values.yaml
```
