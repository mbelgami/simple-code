{{/* Generic stateless workload. Context: dict "root" $ "component" "<name>" "cfg" <values> "env" <list> */}}
{{- define "my-app.deployment" -}}
{{- $root := .root -}}
{{- $cfg := .cfg -}}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "my-app.componentName" . }}
  labels:
    {{- include "my-app.componentLabels" . | nindent 4 }}
spec:
  replicas: {{ $cfg.replicaCount }}
  revisionHistoryLimit: 5
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
  selector:
    matchLabels:
      {{- include "my-app.componentSelector" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "my-app.componentLabels" . | nindent 8 }}
      {{- with $cfg.podAnnotations }}
      annotations:
        {{- toYaml . | nindent 8 }}
      {{- end }}
    spec:
      automountServiceAccountToken: false
      {{- with $root.Values.global.imagePullSecrets }}
      imagePullSecrets:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      securityContext:
        {{- toYaml $root.Values.podSecurityContext | nindent 8 }}
      {{- with (include "my-app.affinity" . | trim) }}
      {{- . | nindent 6 }}
      {{- end }}
      containers:
        - name: {{ .component }}
          image: "{{ $cfg.image.repository }}:{{ $cfg.image.tag }}"
          imagePullPolicy: {{ $cfg.image.pullPolicy }}
          ports:
            - name: http
              containerPort: {{ $cfg.port }}
              protocol: TCP
          {{- with .env }}
          env:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          readinessProbe:
            httpGet:
              path: {{ $cfg.probes.readiness }}
              port: http
            initialDelaySeconds: 5
            periodSeconds: 10
          livenessProbe:
            httpGet:
              path: {{ $cfg.probes.liveness }}
              port: http
            initialDelaySeconds: 15
            periodSeconds: 20
          resources:
            {{- toYaml $cfg.resources | nindent 12 }}
          securityContext:
            {{- toYaml $root.Values.containerSecurityContext | nindent 12 }}
          volumeMounts:
            {{- range $i, $p := $cfg.writablePaths }}
            - name: writable-{{ $i }}
              mountPath: {{ $p }}
            {{- end }}
      volumes:
        {{- range $i, $p := $cfg.writablePaths }}
        - name: writable-{{ $i }}
          emptyDir: {}
        {{- end }}
{{- end }}

{{- define "my-app.service" -}}
apiVersion: v1
kind: Service
metadata:
  name: {{ include "my-app.componentName" . }}
  labels:
    {{- include "my-app.componentLabels" . | nindent 4 }}
spec:
  type: ClusterIP
  selector:
    {{- include "my-app.componentSelector" . | nindent 4 }}
  ports:
    - name: http
      port: {{ .cfg.servicePort }}
      targetPort: http
      protocol: TCP
{{- end }}

{{- define "my-app.pdb" -}}
{{- if .cfg.pdb.enabled }}
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: {{ include "my-app.componentName" . }}
  labels:
    {{- include "my-app.componentLabels" . | nindent 4 }}
spec:
  minAvailable: {{ .cfg.pdb.minAvailable }}
  selector:
    matchLabels:
      {{- include "my-app.componentSelector" . | nindent 6 }}
{{- end }}
{{- end }}

{{/* Deployment + Service (+ PDB) for one component. */}}
{{- define "my-app.component" -}}
{{ include "my-app.deployment" . }}
---
{{ include "my-app.service" . }}
{{- with (include "my-app.pdb" . | trim) }}
---
{{ . }}
{{- end }}
{{- end }}
