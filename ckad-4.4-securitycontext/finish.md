# Review the evidence

Use process identity and volume metadata to explain the file's group. Compare the effective capability mask with the bounding mask. Distinguish the kubelet's container status from the API server's Pod Security refusal. Inside the admitted Pod, locate the proof that seccomp and `no_new_privs` are active.

## Optional speed drills

Try the module's drills without looking back at the earlier manifests. Use the same pinned BusyBox image from the steps. Leave `drill6` running for inspection. After proving each of the other drills, delete its Pod.

| Pod | Namespace | Practice and expected proof |
| --- | --- | --- |
| `drill1` | `sc-lab` | Set UID and primary GID to 2000. Run `id` and look for `uid=2000 gid=2000 groups=2000`. |
| `drill2` | `sc-lab` | Set Pod-level `runAsNonRoot: true` and container-level `runAsUser: 0`. Wait for `CreateContainerConfigError` and read the container's waiting message. It contains `container's runAsUser breaks non-root policy`. |
| `drill3` | `sc-lab` | Drop all capabilities and add only `NET_ADMIN` for a root process. Read `CapEff` from `/proc/1/status`. Bit 12 gives `0000000000001000`. |
| `drill4` | `sc-lab` | Use UID 1000, a read-only root, and an `emptyDir` at `/tmp`. Write `/tmp/test`, then use `kd-sc-refused 'touch: /etc/test: Read-only file system' kd-sc -n sc-lab exec drill4 -- timeout 20 touch /etc/test` to confirm the root filesystem refusal. |
| `drill5` | `sc-lab` | Run as root with only `fsGroup: 2000` and an `emptyDir` at `/data`. Write `/data/file` and use `stat -c '%u %g %A %n' /data /data/file`. Expect owner 0, group 2000 on both, and the setgid bit on the directory. |
| `drill6` | `sc-restricted` | Use UID and primary GID 1000, `runAsNonRoot: true`, `fsGroup: 2000`, `RuntimeDefault` seccomp, no privilege escalation, a read-only root, and drop all capabilities. Mount an `emptyDir` at `/data`. Verify with `id`, check that a file there is owned by UID 1000 and GID 2000, and read the stored Pod and container security contexts. |

Continue to [CKAD 4.5: ServiceAccounts](https://killercoda.com/kubedojo/scenario/ckad-4.5-serviceaccounts).
