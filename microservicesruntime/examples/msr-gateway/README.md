# MSR with Kubernetes Gateway API

This example demonstrates how to configure the Microservices Runtime (MSR) deployment using the [Kubernetes Gateway API](https://gateway-api.sigs.k8s.io/) (`Gateway` and `HTTPRoute` resources).

## Prerequisites

- A Kubernetes cluster with Gateway API CRDs installed:
  ```shell
  kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.2.0/standard-install.yaml
  ```
- A Gateway API controller (such as [Envoy Gateway](https://gateway.envoyproxy.io/), [Istio](https://istio.io/), [Cilium](https://cilium.io/), or [Contour](https://projectcontour.io/)) running in your cluster.

## How It Works

The chart creates:
1. **`Gateway`**: A Gateway resource that defines the network listeners (port, protocol, allowed route namespaces) and references the `GatewayClass` (`gateway.className`).
2. **`HTTPRoute`**: An HTTPRoute resource that attaches to the Gateway via `parentRefs` and defines routing rules (hostnames, path matches, and backend service port).

## Values

Reference [`values.yaml`](./values.yaml) in this directory:

```yaml
ingress:
  enabled: false

gateway:
  enabled: true
  defaultHostname: msr.mydomain.com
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
          port: 5555
```

## Advanced Scenarios

### Using an Existing Gateway

If your Gateway is managed by cluster administrators or deployed separately, set `gateway.create: false` and specify `gateway.parentRefs`:

```yaml
ingress:
  enabled: false

gateway:
  enabled: true
  create: false
  defaultHostname: msr.mydomain.com
  parentRefs:
    - name: shared-gateway
      namespace: gateway-system
      sectionName: http
  hosts:
    - host: ""
      paths:
        - path: /
          pathType: PathPrefix
          port: 5555
```

### Gateway with TLS Termination

To configure HTTPS termination on the Gateway:

```yaml
ingress:
  enabled: false

gateway:
  enabled: true
  defaultHostname: msr.mydomain.com
  className: eg
  tls:
    - secretName: msr-tls-secret
      hosts:
        - msr.mydomain.com
  hosts:
    - host: "msr.mydomain.com"
      paths:
        - path: /
          pathType: PathPrefix
          port: 5555
```

## Install

```shell
helm install wm-msr webmethods/microservicesruntime \
  -f values.yaml
```
