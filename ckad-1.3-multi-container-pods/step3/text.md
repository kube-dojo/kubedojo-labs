# Format metrics with an adapter

Create Pod `adapter-pod` in `multi-lab` with two `busybox:1.36` containers. Mount an `emptyDir` named `metrics` at `/metrics` in both.

- Have `app` append a timestamp, the name `cpu_usage` and an integer from 0 to 99 to `/metrics/raw.log` every five seconds.
- Have `transformer` wait for the first line, then follow the file and write each line to `/metrics/formatted.log` prefixed with `METRIC: `.

Check at least two records in the transformer against the source. A raw record such as `1700000000 cpu_usage 42` should become `METRIC: 1700000000 cpu_usage 42`.

## Hint

Use `tail -f` with a `while read -r line` loop. Quote the YAML heredoc to keep shell variables intact.
