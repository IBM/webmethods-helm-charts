# Helm Chart Repository for IBM webMethods Products and Components

This repository contains a collection of Helm charts for various webMethods components. The section *Available Charts* provides more information about the contents. We test and develop all Helm Charts for webMethods release versions 10.15 and 11.x. The App Version specified in the charts indicates the minimum supported version only.

## Adding the Helm Chart Repository

To add this Helm chart repository to your Helm CLI, run the following command:

```shell
helm repo add webmethods https://ibm.github.io/webmethods-helm-charts/charts
```

To list the content of repository, type `helm search repo webmethods`


## Available Charts

| Chart | Latest Chart Version | Minimum App Version | Description |
| :--- | :---: | :---: | :--- |
| [apigateway](apigateway/helm/README.md) | ![apigateway](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.apigateway%5B0%5D.version&label=version&color=blue) | ![apigateway](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.apigateway%5B0%5D.appVersion&label=app&color=green) | API Gateway |
| [microservicesruntime](microservicesruntime/helm/README.md) | ![microservicesruntime](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.microservicesruntime%5B0%5D.version&label=version&color=blue) | ![microservicesruntime](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.microservicesruntime%5B0%5D.appVersion&label=app&color=green) | Microservices Runtime (MSR) |
| [universalmessaging](universalmessaging/helm/README.md) | ![universalmessaging](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.universalmessaging%5B0%5D.version&label=version&color=blue) | ![universalmessaging](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.universalmessaging%5B0%5D.appVersion&label=app&color=green) | Universal Messaging (UM) |
| [apicontrolplane](apicontrolplane/helm/README.md) | ![apicontrolplane](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.apicontrolplane%5B0%5D.version&label=version&color=blue) | ![apicontrolplane](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.apicontrolplane%5B0%5D.appVersion&label=app&color=green) | API Control Plane |
| [developerportal](developerportal/helm/README.md) | ![developerportal](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.developerportal%5B0%5D.version&label=version&color=blue) | ![developerportal](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.developerportal%5B0%5D.appVersion&label=app&color=green) | Developer Portal |
| [mywebmethodsserver](mywebmethodsserver/helm/README.md) | ![mywebmethodsserver](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.mywebmethodsserver%5B0%5D.version&label=version&color=blue) | ![mywebmethodsserver](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.mywebmethodsserver%5B0%5D.appVersion&label=app&color=green) | My webMethods Server (MWS) |
| [apianalyticstore](apianalyticstore/helm/README.md) | ![apianalyticstore](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.apianalyticstore%5B0%5D.version&label=version&color=blue) | ![apianalyticstore](https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fibm.github.io%2Fwebmethods-helm-charts%2Fcharts%2Findex.yaml&query=%24.entries.apianalyticstore%5B0%5D.appVersion&label=app&color=green) | API Analytics Store |


- ⚠️ `terracottabigmemorymax` was moved to [https://containers.webmethods.io/charts](https://containers.webmethods.io/charts)
- ⚠️ `terracotta` was moved to [https://containers.webmethods.io/charts](https://containers.webmethods.io/charts)

## Available Charts READMEs

Each chart has a README for *how to use* and lists some prerequisites.

| Chart Name                                                                                                              | Description              |
|-------------------------------------------------------------------------------------------------------------------------|--------------------------|
| [apigateway](https://github.com/IBM/webmethods-helm-charts/blob/main/apigateway/helm/README.md)                         | API Gateway              |
| [apicontrolplane](https://github.com/IBM/webmethods-helm-charts/blob/main/apicontrolplane/helm/README.md)               | API Control Plane        |
| [developerportal](https://github.com/IBM/webmethods-helm-charts/blob/main/developerportal/helm/README.md)               | webMethods Developer Portal |
| [microservicesruntime](https://github.com/IBM/webmethods-helm-charts/blob/main/microservicesruntime/helm/README.md)     | Microservices Runtime (MSR) |
| [mywebmethodsserver](https://github.com/IBM/webmethods-helm-charts/blob/main/mywebmethodsserver/helm/README.md)         | My webMethods Server (MWS) |
| [universalmessaging](https://github.com/IBM/webmethods-helm-charts/blob/main/universalmessaging/helm/README.md)         | Universal Messaging (UM) |
| [terracottabigmemorymax](https://containers.webmethods.io/charts)                                                       | Terracotta BigMemoryMax  |
| [terracotta](https://containers.webmethods.io/charts)                                                                   | Terracotta               |
| [apianalyticstore](https://github.com/IBM/webmethods-helm-charts/blob/main/apianalyticstore/helm/README.md)             | Analytic Store (OpenSearch / Elasticsearch )               |

## Chart Versions

Per default, Helm uses the latest version on release installation. If you have successfully installed a webMethods release, you should notice the current used Chart version. Therefore, on further release installation or upgrades (with `helm upgrade --install`) you should use the `--version X.Y.Z` to guarantee that the same is installed everywhere.

## Utilities

To adopt Microservices Runtime for your deployment and environment or to build images, there is a collection of utilities:

| Utility | Description |
| --- | --- |
| [image-builder-dcc](https://github.com/IBM/webmethods-helm-charts/blob/main/utils/image-builder-dcc/README.md) | Script to create Image for Database Component Configurator (DCC) |
| [PostgreSQL](https://github.com/IBM/webmethods-helm-charts/blob/main/utils/postgresql/README.md) | Information to deploy a PostgreSQL database |
| [BPM Demo](https://github.com/IBM/webmethods-helm-charts/blob/main/utils/bpm-demo/README.md) | BPM scenarios to deploy MSR as Process Engine |
| [Image Builder using Azure DevOps](https://github.com/IBM/webmethods-helm-charts/blob/main/utils/image-builder-using-azure-devops/README.md) | webMethods Image builder using Azure DevOps pipelines |

## Contributing

If you want to contribute to this repository, please read the [contributing guidelines](./CONTRIBUTING.md) first.

## Useful links   

📘 Explore the Knowledge Base    
Dive into a wealth of webMethods tutorials and articles in our [IBM webMethods Hybrid Integration TechXchange Community] (https://community.ibm.com/community/user/groups/community-home?CommunityKey=82b75916-ed06-4a13-8eb6-0190da9f1bfa).  

💡 Get Expert Answers    
Stuck or just curious? Ask the webMethods experts directly on our [Forum](https://community.ibm.com/community/user/groups/community-home/digestviewer?communitykey=82b75916-ed06-4a13-8eb6-0190da9f1bfa).  

✍️ Share Your Feedback    
Your input drives our innovation. If you find a bug, please create an issue in the repository.

More to discover
* [Helm Charts: Deploying webMethods Components in Kubernetes](https://community.ibm.com/community/user/viewdocument/helm-charts-deploying-webmethods-c?CommunityKey=82b75916-ed06-4a13-8eb6-0190da9f1bfa&tab=librarydocuments)  
* [What is Develop Anywhere, Deploy Anywhere?](https://community.ibm.com/community/user/blogs/john-carter/2024/08/26/develop-anywhere-deploy-anywhere)
  
## Disclaimer

### IBM Public Repository Disclosure

All content in these repositories including code has been provided by IBM under the associated open source software license and IBM is under no obligation to provide enhancements, updates, or support. IBM developers produced this code as an open source project (not as an IBM product), and IBM makes no assertions as to the level of quality nor security, and will not be maintaining this code going forward.
