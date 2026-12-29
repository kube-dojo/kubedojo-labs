# Hand off a page from an init container

A regular init container must finish before the app starts. A native sidecar is an init container with `restartPolicy: Always` that keeps running. Here the monitor is a regular app container alongside nginx.

Create Pod `full-pattern` in `multi-lab` with an `emptyDir` named `html`.

- Use init container `config-init` with `busybox` to write `Welcome to CKAD!` to `/data/index.html` and log `Configuration written`.
- Mount `html` in container `nginx` (image `nginx`) at `/usr/share/nginx/html`. Expose container port 80.
- Use container `monitor` with `busybox` to read the page from `/data/index.html` every ten seconds and print it to stdout.

Wait for readiness. Inspect the init status, the monitor's file and the page served over localhost. Check that the monitor logs the welcome message at least twice.

## Hint

Use `kubectl exec -n multi-lab full-pattern -c monitor -- wget -qO- http://127.0.0.1/`. The containers share a network namespace.
