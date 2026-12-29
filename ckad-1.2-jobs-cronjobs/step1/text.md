# Run a one-time backup Job

Create `db-backup` in `jobs-lab` using `busybox:1.36`. Run this command in the container.

```sh
sh -c "echo 'Backing up database' && sleep 5 && echo 'Backup complete'"
```

Wait for the Job to complete. Save both log lines to `$HOME/backup-logs.txt`. Check the Pod phase and the Job's completion condition.

## Hint

Use `kubectl create job` with `--` before the command. Read logs with `kubectl logs job/db-backup -n jobs-lab`.
