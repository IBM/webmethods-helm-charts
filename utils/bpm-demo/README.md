
# BPM Demo

This demo describes scenarios for deploying the webMethods BPM components as containers in a Kubernetes cluster. Use it to pick an architecture before you configure the individual Helm charts.

## Components

| Component | What it is | Deployed with |
|---|---|---|
| Process Engine (PE) | Runs the business processes. The PE is not a separate server: it is the `WmPRT` package running on a Microservices Runtime (MSR), together with the `WmMonitor` package. In the diagrams below this is the "PE MSR". | [`microservicesruntime`](../../microservicesruntime/helm/README.md) chart, see the [Process Engine example](../../microservicesruntime/examples/process-engine/README.md) |
| My webMethods Server (MWS) | Central UI for process monitoring and administration, including resubmitting process instances. | [`mywebmethodsserver`](../../mywebmethodsserver/helm/README.md) chart |
| Universal Messaging (UM) | Messaging between the Process Engines, and the Common Directory Service (CDS) topics used for clustering. | [`universalmessaging`](../../universalmessaging/helm/README.md) chart |
| Databases | See [Databases](#databases). | Not part of these charts. For a test database, see [PostgreSQL](../postgresql/README.md). Create the database components with the [Database Component Configurator (DCC)](../image-builder-dcc/README.md). |

### Databases

| Database | Used for | Scope |
|---|---|---|
| Process Engine | Process Engine runtime data of one business domain | One per business domain |
| Process Audit + Archive | Process audit data and archived process data | Central, shared by all domains |
| MWS + CDS | MWS data, central users and the Common Directory Service | Central, shared by MWS and all domains |

### Not covered

- **Task Engine (TE):** not part of these scenarios.
- **Running the scenarios:** this demo describes the architecture only. It contains no values files or install scripts. Configure each component with its own chart and example.

## Concepts

- **Business domain:** a group of business processes that one Process Engine executes and drives. Each domain has its own PE MSR (its own Helm release) and its own Process Engine database. A process runs only in the domain whose PE MSR it is deployed to.
- **Custom processes and packages:** the process models and IS packages of a domain are deployed only to that domain's PE MSR.
- **Shared client prefix:** the webMethods messaging connection of a domain's PE MSR uses a client prefix that is shared within that domain. On UM, each domain appears as one shared client ("Shared Client Domain 01", "Shared Client Domain 02" in the diagrams).
- **Central monitoring and resubmit:** there is one central MWS for all domains. To resubmit a process instance, the MWS Monitor calls the Monitor (`WmMonitor`) on the PE MSR of that instance's domain. MWS therefore needs a network connection to the PE MSR of every domain.
- **CDS:** MWS and the PE MSRs use the Common Directory Service. CDS uses topics on the central UM and the central MWS + CDS database.

## Choosing a scenario

Both scenarios use one central MWS, one central Process Audit + Archive database and one central MWS + CDS database. They differ in where the Process Engine messaging runs.

| | BPM-01: central UM | BPM-02: one UM per domain |
|---|---|---|
| UM for Process Engine messaging | One central UM, one shared client per domain | One UM per domain |
| UM for CDS | The same central UM | A separate central UM |
| Number of UM servers | 1 | Number of domains + 1 |
| If the central UM fails | All domains stop | PE messaging continues in every domain. CDS is affected. |
| If a domain's UM fails | Not applicable | Only that domain stops |
| UM configuration per domain | Not possible, all domains share one UM | Possible, each domain has its own UM |
| Good fit for | Few domains, and UM is used only for PE messaging and CDS | Domains that must be isolated or need their own UM configuration |

In both scenarios, the central databases and MWS remain shared by all domains.

## BPM-01 Scenario - Business domains with a central UM

The following scenario covers a setup with multiple business domains. In each business domain, one Process Engine executes and drives the business processes of that domain.

- One central MWS monitors all business domains.
- To resubmit process instances, the MWS Monitor connects to the Monitor on the PE MSR of each business domain.
- One central UM serves Process Engine messaging for all domains (one shared client per domain) and MWS clustering with the Common Directory Service (CDS).
- The Task Engine is not covered.

![BPM-01: two PE MSR domains, each with its own Process Engine database, connect to one central UM that holds the CDS topics and one shared client per domain. All domains use the central Process Audit + Archive database and the central MWS + CDS database. The central MWS Monitor connects to the Monitor of each domain.](pics/bpm-container-scenario-01.png)

Use this scenario if UM is used only for Process Engine messaging and CDS, and no other messaging workload needs its own UM configuration. Note that the central UM is a single point of failure: if it is not available, all domains are offline.

## BPM-02 Scenario - Business domains with a separate UM per domain

The following scenario covers the same setup with multiple business domains, but each domain uses its own UM for Process Engine messaging.

- One central MWS monitors all business domains.
- To resubmit process instances, the MWS Monitor connects to the Monitor on the PE MSR of each business domain.
- One central UM is used only for MWS clustering with the Common Directory Service (CDS).
- Each domain has its own UM for messaging within the domain and for the Process Engine.
- The Task Engine is not covered.

![BPM-02: two PE MSR domains, each with its own Process Engine database and its own UM (UM Domain 01, UM Domain 02) holding the domain's shared client. A separate central UM holds only the CDS topics. All domains use the central Process Audit + Archive database and the central MWS + CDS database. The central MWS Monitor connects to the Monitor of each domain.](pics/bpm-container-scenario-02.png)

The advantage of this scenario is that you can configure and tune UM for each business domain, and a failure of one domain's UM does not affect the other domains. The domains still share the central MWS, the central UM for CDS, and the central databases.

## Known limitations

The following open issues affect deployments based on these scenarios:

- [#115](https://github.com/IBM/webmethods-helm-charts/issues/115) and [#122](https://github.com/IBM/webmethods-helm-charts/issues/122): the Process Engine example does not create all required UM topics, and does not create them on `helm upgrade`. Check that the `PEBroadcastTopic` and `PERestartTopic` topics exist on the UM of each domain.
- [#118](https://github.com/IBM/webmethods-helm-charts/issues/118): the Process Engine example stores the database passwords and the MWS password in a ConfigMap. Use Kubernetes secrets as shown in [MSR using Kubernetes Secrets](../../microservicesruntime/examples/msr-using-secrets/README.md).
- [#121](https://github.com/IBM/webmethods-helm-charts/issues/121): the configuration for running more than one PE MSR replica per domain is not yet confirmed.
- [#116](https://github.com/IBM/webmethods-helm-charts/issues/116), [#117](https://github.com/IBM/webmethods-helm-charts/issues/117) and [#119](https://github.com/IBM/webmethods-helm-charts/issues/119): limitations of the MWS chart for database credentials and for clusters with restricted security policies.
- The MWS chart has no dedicated settings for MWS clustering with CDS. Both scenarios assume that MWS is configured for CDS.
