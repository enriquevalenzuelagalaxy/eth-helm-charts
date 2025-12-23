{{/*
Get the namespace for resources
*/}}
{{- define "ethereum-full-nodes.namespace" -}}
{{- if .Values.namespace.name }}
{{- .Values.namespace.name }}
{{- else }}
{{- .Release.Namespace }}
{{- end }}
{{- end }}

{{/*
Expand the name of the chart.
*/}}
{{- define "ethereum-full-nodes.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "ethereum-full-nodes.fullname" -}}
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
{{- define "ethereum-full-nodes.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "ethereum-full-nodes.labels" -}}
helm.sh/chart: {{ include "ethereum-full-nodes.chart" . }}
{{ include "ethereum-full-nodes.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
ethereum.bce.io/region: {{ .Values.region }}
ethereum.bce.io/network: {{ .Values.network }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "ethereum-full-nodes.selectorLabels" -}}
app.kubernetes.io/name: {{ include "ethereum-full-nodes.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "ethereum-full-nodes.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "ethereum-full-nodes.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Generate combo instance name: <combo>-<index>
*/}}
{{- define "ethereum-full-nodes.comboName" -}}
{{- printf "%s-%d" .combo (int .index) }}
{{- end }}

{{/*
Generate execution client name for a combo instance
*/}}
{{- define "ethereum-full-nodes.executionName" -}}
{{- printf "%s-%d-execution" .combo (int .index) }}
{{- end }}

{{/*
Generate beacon client name for a combo instance
*/}}
{{- define "ethereum-full-nodes.beaconName" -}}
{{- printf "%s-%d-beacon" .combo (int .index) }}
{{- end }}

{{/*
Labels for a specific combo instance
*/}}
{{- define "ethereum-full-nodes.comboLabels" -}}
{{ include "ethereum-full-nodes.labels" .root }}
ethereum.bce.io/combo: {{ .combo }}
ethereum.bce.io/combo-index: {{ .index | quote }}
{{- end }}

{{/*
Selector labels for execution client
*/}}
{{- define "ethereum-full-nodes.executionSelectorLabels" -}}
app.kubernetes.io/name: {{ include "ethereum-full-nodes.name" .root }}
app.kubernetes.io/instance: {{ .root.Release.Name }}
app.kubernetes.io/component: execution
ethereum.bce.io/combo: {{ .combo }}
ethereum.bce.io/combo-index: {{ .index | quote }}
{{- end }}

{{/*
Selector labels for beacon client
*/}}
{{- define "ethereum-full-nodes.beaconSelectorLabels" -}}
app.kubernetes.io/name: {{ include "ethereum-full-nodes.name" .root }}
app.kubernetes.io/instance: {{ .root.Release.Name }}
app.kubernetes.io/component: beacon
ethereum.bce.io/combo: {{ .combo }}
ethereum.bce.io/combo-index: {{ .index | quote }}
{{- end }}

{{/*
Get execution client type from combo name
*/}}
{{- define "ethereum-full-nodes.executionClient" -}}
{{- $parts := splitList "-" . }}
{{- index $parts 0 }}
{{- end }}

{{/*
Get beacon client type from combo name
*/}}
{{- define "ethereum-full-nodes.beaconClient" -}}
{{- $parts := splitList "-" . }}
{{- index $parts 1 }}
{{- end }}

{{/*
Generate JWT secret name for a combo instance
*/}}
{{- define "ethereum-full-nodes.jwtSecretName" -}}
{{- printf "%s-%d-jwt" .combo (int .index) }}
{{- end }}

{{/*
Merge resources with defaults
*/}}
{{- define "ethereum-full-nodes.executionResources" -}}
{{- if .config.resources }}
{{- toYaml .config.resources }}
{{- else }}
{{- toYaml .defaults }}
{{- end }}
{{- end }}

{{/*
Merge resources with defaults for beacon
*/}}
{{- define "ethereum-full-nodes.beaconResources" -}}
{{- if .config.resources }}
{{- toYaml .config.resources }}
{{- else }}
{{- toYaml .defaults }}
{{- end }}
{{- end }}

{{/*
Get node selector - combo specific or default
*/}}
{{- define "ethereum-full-nodes.nodeSelector" -}}
{{- if .specific }}
{{- toYaml .specific }}
{{- else if .default }}
{{- toYaml .default }}
{{- else }}
{}
{{- end }}
{{- end }}

{{/*
Get tolerations - combo specific or default
*/}}
{{- define "ethereum-full-nodes.tolerations" -}}
{{- if .specific }}
{{- toYaml .specific }}
{{- else if .default }}
{{- toYaml .default }}
{{- else }}
[]
{{- end }}
{{- end }}

{{/*
Generate execution client command based on client type
*/}}
{{- define "ethereum-full-nodes.executionCommand" -}}
{{- $client := include "ethereum-full-nodes.executionClient" .combo }}
{{- if eq $client "geth" }}
command: ["geth"]
{{- else if eq $client "besu" }}
command: ["besu"]
{{- else if eq $client "nethermind" }}
{{- /* Nethermind uses ENTRYPOINT in docker image, no command override needed */ -}}
{{- else if eq $client "reth" }}
command: ["reth", "node"]
{{- end }}
{{- end }}

{{/*
Generate execution client args based on client type
*/}}
{{- define "ethereum-full-nodes.executionArgs" -}}
{{- $client := include "ethereum-full-nodes.executionClient" .combo }}
{{- $network := .network }}
args:
{{- if eq $client "geth" }}
  - --{{ $network }}
  - --datadir=/data
  - --http
  - --http.addr=0.0.0.0
  - --http.port=8545
  - --http.vhosts=*
  - --http.corsdomain=*
  - --ws
  - --ws.addr=0.0.0.0
  - --ws.port=8546
  - --ws.origins=*
  - --authrpc.addr=0.0.0.0
  - --authrpc.port=8551
  - --authrpc.vhosts=*
  - --authrpc.jwtsecret=/jwt/jwt.hex
  - --metrics
  - --metrics.addr=0.0.0.0
  - --metrics.port=6060
{{- else if eq $client "besu" }}
  - --network={{ $network }}
  - --data-path=/data
  - --rpc-http-enabled=true
  - --rpc-http-host=0.0.0.0
  - --rpc-http-port=8545
  - --rpc-http-cors-origins=*
  - --host-allowlist=*
  - --rpc-ws-enabled=true
  - --rpc-ws-host=0.0.0.0
  - --rpc-ws-port=8546
  - --engine-rpc-enabled=true
  - --engine-host-allowlist=*
  - --engine-rpc-port=8551
  - --engine-jwt-secret=/jwt/jwt.hex
  - --metrics-enabled=true
  - --metrics-host=0.0.0.0
  - --metrics-port=9545
{{- else if eq $client "nethermind" }}
  - --config={{ $network }}
  - --data-dir=/data
  - --Sync.SnapSync=true
  - --Init.WebSocketsEnabled=true
  - --JsonRpc.Enabled=true
  - --JsonRpc.Host=0.0.0.0
  - --JsonRpc.Port=8545
  - --JsonRpc.WebSocketsPort=8546
  - --JsonRpc.EngineHost=0.0.0.0
  - --JsonRpc.EnginePort=8551
  - --JsonRpc.JwtSecretFile=/jwt/jwt.hex
  - --JsonRpc.UnsecureDevNoRpcAuthentication=true
  - --Metrics.Enabled=true
  - --Metrics.ExposeHost=0.0.0.0
  - --Metrics.ExposePort=9545
  - --HealthChecks.Enabled=true
{{- end }}
{{- range .extraArgs }}
  - {{ . }}
{{- end }}
{{- end }}

{{/*
Generate beacon client command based on client type
*/}}
{{- define "ethereum-full-nodes.beaconCommand" -}}
{{- $client := include "ethereum-full-nodes.beaconClient" .combo }}
{{- if eq $client "lighthouse" }}
command: ["lighthouse", "bn"]
{{- else if eq $client "teku" }}
command: ["teku"]
{{- else if eq $client "prysm" }}
command: ["beacon-chain"]
{{- else if eq $client "lodestar" }}
command: ["lodestar", "beacon"]
{{- end }}
{{- end }}

{{/*
Generate beacon client args based on client type
*/}}
{{- define "ethereum-full-nodes.beaconArgs" -}}
{{- $client := include "ethereum-full-nodes.beaconClient" .combo }}
{{- $network := .network }}
{{- $executionEndpoint := .executionEndpoint }}
{{- $mevBoostEndpoint := .mevBoostEndpoint }}
{{- $checkpointSyncUrl := .checkpointSyncUrl }}
{{- $graffiti := .graffiti }}
{{- $suggestedFeeRecipient := .suggestedFeeRecipient }}
args:
{{- if eq $client "lighthouse" }}
  - --network={{ $network }}
  - --datadir=/data
  - --execution-endpoint={{ $executionEndpoint }}
  - --execution-jwt=/jwt/jwt.hex
  - --http
  - --http-address=0.0.0.0
  - --http-port=5052
  - --metrics
  - --metrics-address=0.0.0.0
  - --metrics-port=5054
  - --validator-monitor-auto
  {{- if $graffiti }}
  - --graffiti={{ $graffiti }}
  {{- end }}
  {{- if $checkpointSyncUrl }}
  - --checkpoint-sync-url={{ $checkpointSyncUrl }}
  {{- end }}
  {{- if $mevBoostEndpoint }}
  - --builder={{ $mevBoostEndpoint }}
  {{- end }}
  {{- if $suggestedFeeRecipient }}
  - --suggested-fee-recipient={{ $suggestedFeeRecipient }}
  {{- end }}
{{- else if eq $client "teku" }}
  - --network={{ $network }}
  - --data-path=/data
  - --ee-endpoint={{ $executionEndpoint }}
  - --ee-jwt-secret-file=/jwt/jwt.hex
  - --rest-api-enabled=true
  - --rest-api-interface=0.0.0.0
  - --rest-api-port=5052
  - --rest-api-host-allowlist=*
  - --metrics-enabled=true
  - --metrics-interface=0.0.0.0
  - --metrics-port=8008
  - --Xrest-api-validator-threads=4
  - --Xnetwork-async-p2p-max-queue=40000
  - --Xvalidator-executor-max-queue-size=40000
  - --Xnetwork-async-beaconchain-max-queue=40000
  {{- if $graffiti }}
  - --validators-graffiti={{ $graffiti }}
  - --validators-graffiti-client-append-format=DISABLED
  {{- end }}
  {{- if $checkpointSyncUrl }}
  - --initial-state={{ $checkpointSyncUrl }}/eth/v2/debug/beacon/states/finalized
  {{- end }}
  {{- if $mevBoostEndpoint }}
  - --builder-endpoint={{ $mevBoostEndpoint }}
  {{- end }}
  {{- if $suggestedFeeRecipient }}
  - --validators-proposer-default-fee-recipient={{ $suggestedFeeRecipient }}
  {{- end }}
{{- else if eq $client "prysm" }}
  - --{{ $network }}
  - --datadir=/data
  - --execution-endpoint={{ $executionEndpoint }}
  - --jwt-secret=/jwt/jwt.hex
  - --grpc-gateway-host=0.0.0.0
  - --grpc-gateway-port=5052
  - --monitoring-host=0.0.0.0
  - --monitoring-port=8080
  {{- if $graffiti }}
  - --graffiti={{ $graffiti }}
  {{- end }}
  {{- if $checkpointSyncUrl }}
  - --checkpoint-sync-url={{ $checkpointSyncUrl }}
  - --genesis-beacon-api-url={{ $checkpointSyncUrl }}
  {{- end }}
  {{- if $mevBoostEndpoint }}
  - --http-mev-relay={{ $mevBoostEndpoint }}
  {{- end }}
{{- end }}
{{- range .extraArgs }}
  - {{ . }}
{{- end }}
{{- end }}

{{/*
Get execution client metrics port based on client type
*/}}
{{- define "ethereum-full-nodes.executionMetricsPort" -}}
{{- $client := include "ethereum-full-nodes.executionClient" . }}
{{- if eq $client "geth" }}6060{{- else if eq $client "besu" }}9545{{- else if eq $client "nethermind" }}9545{{- else if eq $client "reth" }}9001{{- else }}6060{{- end }}
{{- end }}

{{/*
Get beacon client metrics port based on client type
*/}}
{{- define "ethereum-full-nodes.beaconMetricsPort" -}}
{{- $client := include "ethereum-full-nodes.beaconClient" . }}
{{- if eq $client "lighthouse" }}5054{{- else if eq $client "teku" }}8008{{- else if eq $client "prysm" }}8080{{- else if eq $client "lodestar" }}8008{{- else }}5054{{- end }}
{{- end }}

{{/*
Get execution client metrics path based on client type
*/}}
{{- define "ethereum-full-nodes.executionMetricsPath" -}}
{{- $client := include "ethereum-full-nodes.executionClient" . }}
{{- if eq $client "geth" }}/debug/metrics/prometheus{{- else }}/metrics{{- end }}
{{- end }}
