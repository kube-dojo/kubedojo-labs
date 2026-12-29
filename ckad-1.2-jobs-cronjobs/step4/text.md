# Diagnose and replace a failed Job

Inspect `broken-job` in `jobs-lab`. Find a failed Pod and save its diagnostic log to `$HOME/broken-job.log` before deleting the Job. Compare the message with the container exit code.

Create `fixed-job` with `backoffLimit: 2` and `restartPolicy: Never`. Use a `worker` container running `busybox:1.36` with `sh -c "echo Success; exit 0"`. Wait for completion and inspect its logs.

## Hint

Use `kubectl logs job/broken-job -n jobs-lab` before deleting it. A failed Job's Pods can disappear when the Job is deleted.
