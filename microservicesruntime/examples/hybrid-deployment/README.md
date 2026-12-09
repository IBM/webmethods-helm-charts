# Hybrid Deployment

This example demonstrates a hybrid deployment model that combines GitOps-managed webMethods Microservices Runtime (MSR) infrastructure with application deployments performed by webMethods Deployer directly on running replicas, without requiring Pod restarts for supported asset changes. This pattern is primarily designed for initial **lift-and-shift** migrations when containerizing existing Integration Servers. It is intended as an interim transitional step rather than a long-term target architecture; future phases should transition to fully **immutable container deployments**.

> [!NOTE]
> This example is based on webMethods Microservices Runtime > v12 (installation path `/opt/webmethods`). For versions < v12, adjust the installation paths to `/opt/softwareag` (e.g., `installDir`, volume mounts, and probe commands).

## Scenario

Three MSR replicas run as a StatefulSet. Each replica has its own persistent volume for packages, configuration and deployment state. An existing shared RWX volume holds approved application releases and is mounted read-only.

```mermaid
flowchart TD
    Clients[Runtime consumers] --> Runtime[Runtime Service :5555<br/>Ready replicas only]
    Deployer[webMethods Deployer] --> Gateway[Optional private Gateway<br/>Replica-specific HTTPRoutes]
    Deployer -. In-cluster access .-> S0
    Deployer -. In-cluster access .-> S1
    Deployer -. In-cluster access .-> S2
    Gateway --> S0[Replica Service 0 :5560]
    Gateway --> S1[Replica Service 1 :5560]
    Gateway --> S2[Replica Service 2 :5560]
    subgraph STS[StatefulSet · Parallel · OnDelete]
        P0[MSR-0<br/>Ready] --> V0[(Replica PVC 0)]
        P1[MSR-1<br/>Maintenance] --> V1[(Replica PVC 1)]
        P2[MSR-2<br/>Ready] --> V2[(Replica PVC 2)]
        I0[Init 0] -. Synchronize .-> V0
        I1[Init 1] -. Synchronize .-> V1
        I2[Init 2] -. Synchronize .-> V2
    end
    Runtime --> P0
    Runtime --> P2
    S0 --> P0
    S1 --> P1
    S2 --> P2
    Releases[(Approved releases<br/>Shared RWX PVC · read-only)] -.-> I0
    Releases -.-> I1
    Releases -.-> I2
    classDef ready fill:#dcfce7,stroke:#16a34a,color:#14532d
    classDef maintenance fill:#ffedd5,stroke:#d97706,color:#78350f
    classDef deployment fill:#dbeafe,stroke:#2563eb,color:#1e3a8a
    class P0,P2 ready
    class P1 maintenance
    class Gateway,S0,S1,S2 deployment
```

During deployment, a replica is placed in maintenance mode using a persistent marker. Its readiness probe fails, removing it from normal runtime traffic, while its dedicated deployment Service remains accessible to Deployer. After in-flight work is drained, assets can be deployed and validated before the replica is reactivated. Liveness remains independent of maintenance mode.

An init container initializes new replicas or synchronizes outdated replicas with approved releases before MSR starts. Persistent maintenance and deployment markers survive Pod restarts. Synchronization must not overwrite an in-progress deployment or reactivate a replica automatically. No additional sidecar, controller or HPA is required.

## Helm values

### `values.yaml`

| Value | Purpose |
|---|---|
| `fullnameOverride: hybrid-msr` | Predictable StatefulSet and Service names. |
| `statefulSet: true`, `replicaCount: 3` | Three replicas with stable identities. |
| `autoscaling.enabled: false` | Replica count is managed explicitly. |
| `image`, `imagePullSecrets` | Custom MSR image and registry credentials. |
| `persistence.enabled: false` | Avoids the chart's single shared asset PVC. |
| `volumeClaimTemplates` | Creates an individual 20 Gi RWO PVC (`replica-assets`) per replica. |
| `extraEnvs` | Enables native package externalization (`EXTERNALIZE_PACKAGES`) and configuration persistence (`PERSIST_CONFIGS`), using `HOST_DIR` and `SERVICE_NAME`. |
| `extraVolumes`, `extraVolumeMounts` | Mounts replica assets at `/opt/webmethods/IntegrationServer/pv` and the existing `hybrid-approved-releases` PVC at `/approved-releases` (read-only). |
| `extraInitContainers` | Runs the embedded Bash synchronization script using standard Red Hat UBI 9. |
| `extraPorts` | Declares the named `deployer` container port (5560). |
| `microservicesruntime.propertiesFile.content` | Illustrative configuration for the separate MSR deployment listener; requires version-specific verification and access controls. |
| `microservicesruntime.licenseConfigMap`, `licenseKeyProvided` | References the MSR license. |
| `podSecurityContext` | Sets filesystem group for volume access. |
| `startupProbe`, `livenessProbe` | Checks startup and runtime health independently of maintenance state. |
| `readinessProbe` | Requires an `active` marker, absence of `maintenance` and `in-progress` markers, and a successful native readiness check. The inherited HTTP probe handler is removed. |
| `service.type: ClusterIP` | Internal runtime Service on port 5555. |
| `ingress.enabled`, `gateway.enabled` | Disabled; runtime exposure is environment-specific. |
| `extraContainers: []` | No additional sidecars. |

Persistent state markers reside under `hybrid-state/` on each replica's PVC. The operational MSR package and external synchronization tooling are responsible for managing these markers, not Helm.

### Chart extension values

These settings are included in `values.yaml` and require the v4 chart patch.

| Value | Purpose |
|---|---|
| `statefulSetOptions.podManagementPolicy: Parallel` | Allows scaling without waiting for preceding replicas to become ready. |
| `statefulSetOptions.updateStrategy.type: OnDelete` | Existing Pods are replaced only when explicitly deleted. |
| `statefulSetOptions.persistentVolumeClaimRetentionPolicy` | Retains replica PVCs on scale-down and StatefulSet deletion. |
| `headlessService.enabled: true` | Creates the governing headless Service for stable Pod network identities. |
| `replicaServices.enabled: true` | Creates `hybrid-msr-0-deploy`, `hybrid-msr-1-deploy` and `hybrid-msr-2-deploy`. |
| `replicaServices.publishNotReadyAddresses: true` | Keeps deployment endpoints reachable during maintenance. |
| `replicaServices.ports` | Exposes port 5560 on each dedicated Service. |
| `replicaServices.routes.enabled: false` | Optional per-replica HTTPRoutes; disabled by default. |
| `replicaServices.routes.parentRefs`, `hostnames`, `port` | Existing private Gateway reference, one unique hostname per replica and deployment backend port. |

The runtime Service must **not** publish unready addresses. Keep deployment access private and authenticated. If HTTPRoutes are enabled, update the hostname list when scaling and verify the Gateway implementation routes to maintenance replicas.

## Configuration and prerequisites

Use the consolidated values file with the extended chart.

```bash
helm upgrade --install hybrid ./microservicesruntime/helm \
  --namespace hybrid --create-namespace \
  -f microservicesruntime/examples/hybrid-deployment/values.yaml
```

Replace the illustrative image references and provide the operational MSR package, Deployer target components, license, registry credentials and approved release PVC. These are external prerequisites, not supplied by this example. Verify MSR listener properties, storage layout, permissions and health endpoints against the selected image. Use a fresh StatefulSet for the lifecycle settings; changing immutable fields of an existing StatefulSet may require recreation.

The chart extensions are opt-in and proposed, not a released IBM feature. Full Helm rendering and runtime integration have not been independently validated.

## Build the release-sync container

Build the image from the example directory using Podman (or replace `podman` with `docker`). The `Containerfile` uses Red Hat UBI 9, installs rsync at build time and copies `synchronize-release.sh` into the image. Its entrypoint executes the script as UID/GID 1724.

```bash
cd microservicesruntime/examples/hybrid-deployment

IMAGE=ghcr.io/<organization>/msr-release-sync:1.0.0
podman build -f Containerfile -t "$IMAGE" .
podman login ghcr.io
podman push "$IMAGE"
```

Replace `<organization>` with your registry namespace before executing the commands. Ensure the cluster can pull the image, using the configured `imagePullSecrets` for a private registry.

In `values.yaml`, update the existing `extraInitContainers` entry named `synchronize-release` to reference the published image:

```yaml
extraInitContainers:
  - name: synchronize-release
    image: ghcr.io/<organization>/msr-release-sync:1.0.0
    imagePullPolicy: IfNotPresent
    # Retain the existing securityContext, env and volumeMounts.
```

Remove the existing `command` and `args` fields (including the embedded script) so the image entrypoint is used. Retain the volume mounts, environment variables and security context. No runtime package installation is necessary. For production, pin the base and published images by digest.

**Current example status:** The supplied standalone script and values file still implement the earlier staging/coreutils synchronization. Building the Containerfile packages that script; installing rsync alone does not switch the algorithm to rsync. Replace the script with the direct-rsync implementation before building if that behavior is required. The image build has not been tested.

## Release synchronization

The init container runs `synchronize-release.sh` before MSR starts. The currently supplied values embed the script; the image-based alternative above packages it in a prebuilt UBI 9 container instead. It runs on Pod creation or recreation, not as a continuous synchronization process or necessarily on an MSR container-only restart.

### Approved release repository

The shared RWX PVC is mounted read-only at `/approved-releases`:

```text
/approved-releases/
├── current                 # approved release ID, e.g. 1.1.0
└── releases/
    ├── 1.0.0/
    │   ├── READY
    │   ├── packages/
    │   └── config/
    └── 1.1.0/
        ├── READY
        ├── packages/
        └── config/
```

Each release contains complete externalized package and environment-compatible configuration trees. The publisher validates the contents, creates `READY` last and atomically replaces `current`. Published releases are immutable and must remain available while referenced by pending transactions.

### Replica storage

The same individual replica PVC is mounted at `/replica` in the init container and at `/opt/webmethods/IntegrationServer/pv` in MSR.

```text
/replica/
├── hybrid/
│   ├── packages/
│   └── config/
├── hybrid-state/
│   ├── current-release     # installed release ID
│   ├── active              # eligible for runtime traffic
│   ├── maintenance         # operator isolation marker
│   ├── in-progress         # Deployer transaction marker
│   ├── sync-target         # pending synchronization release
│   └── bootstrap           # first-time initialization marker
├── .hybrid-stage/          # temporary staging tree
└── .hybrid-backup/         # temporary previous tree
```

### Synchronization sequence

```mermaid
flowchart TD
    Start([Init container starts]) --> Tx{Deployer transaction pending?}
    Tx -->|Yes| Preserve[Validate and preserve local assets]
    Tx -->|No| Lock{Maintenance without pending sync?}
    Lock -->|Yes| Preserve
    Lock -->|No| Target[Read pending sync-target or approved current]
    Target --> Same{Release already installed?}
    Same -->|Yes| Cleanup[Validate assets and finish pending cleanup if needed]
    Same -->|No| Check[Validate READY and release directories]
    Check --> Intent[Persist sync-target and bootstrap state if new]
    Intent --> Stage[Stage complete packages and config on replica PVC]
    Stage --> Swap[Move old tree to backup and install staged tree]
    Swap --> Commit[Record current-release]
    Commit --> Activate[Activate new replica only if no operator lock]
    Activate --> Finish[Remove temporary backup and sync markers]
    Preserve --> MSR([Start MSR])
    Cleanup --> MSR
    Finish --> MSR
```

Invalid or conflicting state, incomplete releases and filesystem failures stop initialization. MSR starts only after the init container succeeds. A pending Deployer transaction permits startup for recovery only when local assets are usable and no conflicting synchronization is pending; readiness remains blocked.

| Scenario | Behavior |
|---|---|
| New replica | Install approved release and create `active` after successful bootstrap. |
| Same-release Pod recreation | Skip copying; preserve local packages, configuration and activation state. |
| Outdated replica | Stage and replace package/config trees; retain unrelated service-directory data. |
| Interrupted synchronization | Retry the recorded immutable `sync-target`; finish cleanup if the release was already committed. |
| Maintenance | Preserve local assets and isolation state; resume an already pending synchronization if present. |
| Interrupted Deployer transaction | Preserve assets and start unready for recovery, provided state is consistent. |
| Incomplete release or untracked existing assets | Refuse automatic overwrite or initialization. |

### Coordination with Deployer

1. Set `maintenance` and `in-progress`, remove the replica from runtime traffic and drain in-flight work.
2. Deploy and validate assets using its dedicated deployment Service.
3. Record the actual installed release ID in `current-release` after successful validation.
4. Clear transaction and maintenance markers only when safe; ensure `active` is present to restore runtime eligibility.
5. Advance the shared `current` pointer only when the release is approved for restart and scale-out. Coordinate publication and replica activation to avoid unintended reversion to the previous approved release on Pod recreation.

The operational package or deployment orchestration manages these markers; Helm does not. Existing replicas are never automatically reactivated by synchronization.

### Implementation boundaries

Synchronization is release-level, not file-level delta synchronization: matching IDs avoid copies, while changed IDs replace complete package and configuration trees using Bash and standard coreutils. The staging and backup directories support retry after ordinary interruptions but are not a crash-durable transaction or a permanent backup. Allow sufficient PVC space for staging and backup, use single-writer access, ensure UID/GID 1724 can access the volumes, and take independent backups. Do not copy replica-specific identities, secrets or incompatible encrypted configuration between replicas. Pin the UBI image digest for production.

Interrupted synchronization recovery, execution inside UBI, Helm rendering and MSR integration remain unverified.
