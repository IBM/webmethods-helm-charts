# Universal Messaging with Kubernetes Gateway API

This example demonstrates how to configure Universal Messaging (UM) deployment using the [Kubernetes Gateway API](https://gateway-api.sigs.k8s.io/) (`Gateway` and `HTTPRoute` resources).

## Prerequisites

- A Kubernetes cluster with Gateway API CRDs installed:
  ```shell
  kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.2.0/standard-install.yaml
  ```
- A Gateway API controller (such as [Envoy Gateway](https://gateway.envoyproxy.io/), [Istio](https://istio.io/), [Cilium](https://cilium.io/), or [Contour](https://projectcontour.io/)) running in your cluster.

## How It Works

The chart creates:
1. **`Gateway`**: Defines network listeners on port 80 (or 443 with TLS) referencing `gateway.className`.
2. **`HTTPRoute`**: Attaches to the Gateway via `parentRefs` and defines routing rules mapping paths to the Universal Messaging service (`<fullname>-0`) and port 9000.

## Values

Reference [`values.yaml`](./values.yaml) in this directory:

```yaml
ingress:
  enabled: false

gateway:
  enabled: true
  defaultHostname: um.mydomain.com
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
          port: 9000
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
  defaultHostname: um.mydomain.com
  className: eg
  tls:
    - secretName: um-tls-secret
      hosts:
        - um.mydomain.com
  hosts:
    - host: "um.mydomain.com"
      paths:
        - path: /
          pathType: PathPrefix
          port: 9000
```

## Install

```shell
helm install um webmethods/universalmessaging \
  -f values.yaml
```
