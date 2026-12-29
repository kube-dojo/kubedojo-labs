#!/bin/bash
set -euo pipefail
cat > "$HOME/report-stack.yaml" <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: report-stack
  namespace: volumes-lab
spec:
  securityContext: {fsGroup: 1000}
  initContainers:
  - name: write-report
    image: busybox:1.36
    env:
    - name: POD_UID
      valueFrom: {fieldRef: {fieldPath: metadata.uid}}
    command:
    - sh
    - -c
    - |
      set -eu
      mode=$(cat /config/mode)
      refresh=$(cat /config/refresh_seconds)
      token_len=$(wc -c < /secret/token | tr -d ' ')
      printf '<h1>KubeDojo Volume Lab</h1>\n<p>Mode: %s</p>\n<p>Refresh: %ss</p>\n<p>Token length: %s</p>\n' \
        "$mode" "$refresh" "$token_len" > /site/index.html
      printf 'pod-uid=%s\n' "$POD_UID" >> /audit/runs.log
    volumeMounts:
    - {name: generated-site, mountPath: /site}
    - {name: report-config, mountPath: /config, readOnly: true}
    - {name: report-token, mountPath: /secret, readOnly: true}
    - {name: audit, mountPath: /audit}
  containers:
  - name: web
    image: nginx:1.27-alpine
    volumeMounts:
    - {name: generated-site, mountPath: /usr/share/nginx/html}
    - {name: audit, mountPath: /audit}
  volumes:
  - {name: generated-site, emptyDir: {}}
  - {name: report-config, configMap: {name: report-config}}
  - {name: report-token, secret: {secretName: report-token, defaultMode: 0400}}
  - {name: audit, persistentVolumeClaim: {claimName: report-audit-pvc}}
YAML
kubectl apply -f "$HOME/report-stack.yaml"
kubectl wait -n volumes-lab --for=condition=Ready pod/report-stack --timeout=100s
kubectl get pvc report-audit-pvc -n volumes-lab
kubectl exec -n volumes-lab report-stack -c web -- cat /usr/share/nginx/html/index.html /audit/runs.log
