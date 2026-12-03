# Mount the Secret as read-only files

Create a Pod that mounts `app-secret` at `/secrets` with `defaultMode: 0400`. List the mount, check the mode on the real files under `..data`, confirm the filesystem type and read-only flag, compare one file with the expected value, and try to write.

```bash
kd-sec apply -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: secret-vol
spec:
  terminationGracePeriodSeconds: 5
  containers:
  - name: app
    image: busybox:1.37.0@sha256:a7dbc319b1438115a207e11930dc4bb3e643dcb3ec0bdd694bb36cd8fad289ec
    command: ['sleep', '3600']
    volumeMounts:
    - name: secrets
      mountPath: /secrets
      readOnly: true
  volumes:
  - name: secrets
    secret:
      secretName: app-secret
      defaultMode: 0400
EOF
kd-sec wait --for=condition=Ready pod/secret-vol --timeout=90s
kd-sec exec secret-vol -- ls -la /secrets
kd-sec exec secret-vol -- stat -c '%a %U %n' /secrets/..data/api-key /secrets/..data/db-password
kd-sec exec secret-vol -- grep ' /secrets ' /proc/mounts
kd-sec exec secret-vol -- sh -c '[ "$(cat /secrets/api-key)" = lab-api-key-placeholder ] && echo "api-key file matches"'
kd-must-fail 'Read-only file system' kd-sec exec secret-vol -- sh -c 'echo changed >/secrets/api-key'
```

Expect `pod/secret-vol created` and `pod/secret-vol condition met`. The listing shows `api-key -> ..data/api-key` and `db-password -> ..data/db-password` as symlinks (`lrwxrwxrwx`), a `..data` symlink pointing at a hidden directory whose name starts with `..` and the current date, and that directory itself. `stat` prints `400 root /secrets/..data/api-key` and `400 root /secrets/..data/db-password`, the `defaultMode` you set. The `/proc/mounts` line shows `/secrets` with the type `tmpfs` and options that start with `ro`. The comparison prints `api-key file matches`.

The write fails with a shell error that ends in `Read-only file system`, and `kubectl` reports that the command terminated with a nonzero exit code. `kd-must-fail` requires that text, so the refusal is the normal path. An `UNEXPECTED:` line means the container wrote to the read-only Secret volume, or the command failed for another reason; stop and explain it.

The check reads the stored volume and mount, then reads the file modes, the mount entry and the file content inside the container, compares the content with the value it decodes from `app-secret`, and repeats the write that must be refused. The `tmpfs` type and the exact mount options come from the node's kubelet and container runtime, which this lab did not verify on the hosted backend.

Explain why `ls -la /secrets` cannot show the file mode you set, and record the mount's filesystem type and its read-only flag.
