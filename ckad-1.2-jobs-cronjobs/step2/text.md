# Process six indexed items

Create Job `parallel-process` in `jobs-lab` with `completionMode: Indexed`, six completions and parallelism two. Use `restartPolicy: Never` and a `worker` container running `busybox:1.36`.

Each worker should print its own index, then wait three seconds.

```sh
sh -c 'echo Processing item $JOB_COMPLETION_INDEX && sleep 3'
```

Wait for completion. Inspect `status.completedIndexes` and save `status.succeeded` to `$HOME/parallel-count.txt`.

## Hint

Quote the heredoc delimiter so the shell in the Pod expands `$JOB_COMPLETION_INDEX`.
