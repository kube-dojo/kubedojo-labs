# Mount four storage sources

Save the manifest for Pod `report-stack` in `$HOME/report-stack.yaml` and apply it in `volumes-lab`. Set `fsGroup: 1000`.

Use init container `write-report` with `busybox:1.36` and these volumes.

| Volume | Source | Init mount |
| --- | --- | --- |
| `generated-site` | `emptyDir` | `/site` |
| `report-config` | ConfigMap `report-config` | `/config` read-only |
| `report-token` | Secret `report-token`, mode `0400` | `/secret` read-only |
| `audit` | PVC `report-audit-pvc` | `/audit` |

Read the mode, refresh interval and token byte count from the mounts. Write `/site/index.html` with these lines, substituting the values. Keep the token itself out of the report.

```html
<h1>KubeDojo Volume Lab</h1>
<p>Mode: training</p>
<p>Refresh: 60s</p>
<p>Token length: 13</p>
```

Use the downward API to set `POD_UID` from `metadata.uid`. Append `pod-uid=$POD_UID` to `/audit/runs.log`.

Run `web` with `nginx:1.27-alpine`. Mount only `generated-site` at `/usr/share/nginx/html` and `audit` at `/audit`. Wait for readiness and check the claim binding and both files from `web`.

## Hint

Use `wc -c < /secret/token` for the length. The init container can access inputs that the web container never mounts.
