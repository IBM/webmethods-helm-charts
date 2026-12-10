# /*
#  * Copyright (c) 2024 IBM Corporation
#  *
#  * SPDX-License-Identifier: Apache-2.0
#  *
#  *   Licensed under the Apache License, Version 2.0 (the "License");
#  *   you may not use this file except in compliance with the License.
#  *   You may obtain a copy of the License at
#  *
#  *       http://www.apache.org/licenses/LICENSE-2.0
#  *
#  *   Unless required by applicable law or agreed to in writing, software
#  *   distributed under the License is distributed on an "AS IS" BASIS,
#  *   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
#  *   See the License for the specific language governing permissions and
#  *   limitations under the License.
#  *
#  */
{{/*
Expand the name of the chart.
*/}}
{{- define "microservicesruntime.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "microservicesruntime.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "microservicesruntime.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "microservicesruntime.labels" -}}
helm.sh/chart: {{ include "microservicesruntime.chart" . }}
{{ include "microservicesruntime.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "microservicesruntime.selectorLabels" -}}
app.kubernetes.io/name: {{ include "microservicesruntime.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "microservicesruntime.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "microservicesruntime.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Create the name of the license config map
*/}}
{{- define "microservicesruntime.licenseConfigMapName" -}}
{{- default ( printf "%s-%s" (include "common.names.fullname" .) "-license") .Values.microservicesruntime.licenseConfigMap }}
{{- end }}

{{/*
Recursively flattens a nested map into dot-notation properties.
*/}}
{{- define "microservicesruntime.properties.flatten" -}}
  {{- $root := .root -}}
  {{- $prefix := .prefix -}}
  {{- $context := .context -}}
  {{- range $key, $value := $root -}}
    {{- $fullKey := $key -}}
    {{- if $prefix -}}
      {{- $fullKey = printf "%s.%s" $prefix $key -}}
    {{- end -}}
    {{- if kindIs "map" $value -}}
      {{- include "microservicesruntime.properties.flatten" (dict "root" $value "prefix" $fullKey "context" $context) -}}
    {{- else -}}
      {{- if typeIs "string" $value -}}
        {{- printf "%s=%s\n" $fullKey (tpl $value $context) -}}
      {{- else -}}
        {{- printf "%s=%s\n" $fullKey (tpl ($value | toYaml) $context) -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
