# Stream a shared log

Create Pod `shared-vol` in `multi-lab`. Use `busybox:1.36` for both containers and mount the same `emptyDir` named `shared` at `/shared`.

- Have `writer` append the output of `date` to `/shared/log.txt` every five seconds.
- Have `reader` wait for the first line, then follow the file with `tail -F`.

Compare the reader's logs with the file. Check for at least two distinct timestamps.

## Hint

Use `until test -s /shared/log.txt; do sleep 1; done` before starting the reader.
