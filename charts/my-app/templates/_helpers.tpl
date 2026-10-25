{{- define "my-app.name" -}}
{{- .Chart.Name -}}
{{- end }}

{{- define "my-app.fullname" -}}
{{- .Release.Name | trunc 50 | trimSuffix "-" -}}
{{- end }}

{{- define "my-app.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
app.kubernetes.io/name: {{ include "my-app.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: my-app
app.kubernetes.io/managed-by: {{ .Release.Service }}
environment: {{ .Values.environment }}
{{- end }}

{{- define "my-app.selectorLabels" -}}
app.kubernetes.io/name: {{ include "my-app.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/* Component helpers take: dict "root" $ "component" "<name>" */}}
{{- define "my-app.componentLabels" -}}
{{ include "my-app.labels" .root }}
app.kubernetes.io/component: {{ .component }}
{{- end }}

{{- define "my-app.componentSelector" -}}
{{ include "my-app.selectorLabels" .root }}
app.kubernetes.io/component: {{ .component }}
{{- end }}

{{- define "my-app.componentName" -}}
{{- printf "%s-%s" (include "my-app.fullname" .root) .component -}}
{{- end }}

{{- define "my-app.dbSecretName" -}}
{{- .Values.database.auth.existingSecret | default (printf "%s-db" (include "my-app.fullname" .)) -}}
{{- end }}

{{- define "my-app.affinity" -}}
{{- $sel := include "my-app.componentSelector" . -}}
{{- if eq .cfg.antiAffinity "hard" }}
affinity:
  podAntiAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      - topologyKey: kubernetes.io/hostname
        labelSelector:
          matchLabels:
            {{- $sel | nindent 12 }}
    preferredDuringSchedulingIgnoredDuringExecution:
      - weight: 100
        podAffinityTerm:
          topologyKey: topology.kubernetes.io/zone
          labelSelector:
            matchLabels:
              {{- $sel | nindent 14 }}
{{- else if eq .cfg.antiAffinity "soft" }}
affinity:
  podAntiAffinity:
    preferredDuringSchedulingIgnoredDuringExecution:
      - weight: 100
        podAffinityTerm:
          topologyKey: kubernetes.io/hostname
          labelSelector:
            matchLabels:
              {{- $sel | nindent 14 }}
{{- end }}
{{- end }}
