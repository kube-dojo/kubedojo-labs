# Measure what a trailing newline adds

Write the same placeholder into two files, one with and one without a newline, store both as keys of one Secret, and print the decoded size of each key instead of its value. The files live in `$HOME/seclab-files`, the place of the module's run directory. The block is one chain, so any failed step stops the rest with a nonzero status.

```bash
seclab_files="$HOME/seclab-files" &&
  mkdir -p -- "$seclab_files" &&
  printf '%s\n' 'lab-pass' >"$seclab_files/with-newline" &&
  printf '%s' 'lab-pass' >"$seclab_files/exact" &&
  kd-sec create secret generic newline-demo \
    --from-file=with-newline="$seclab_files/with-newline" \
    --from-file=exact="$seclab_files/exact" &&
  enc_exact=$(kd-sec get secret newline-demo -o jsonpath='{.data.exact}') &&
  enc_newline=$(kd-sec get secret newline-demo -o jsonpath='{.data.with-newline}') &&
  printf 'exact: %s bytes, encoded %s\n' "$(printf '%s' "$enc_exact" | base64 -d | wc -c | tr -d ' ')" "$enc_exact" &&
  printf 'with-newline: %s bytes, encoded %s\n' "$(printf '%s' "$enc_newline" | base64 -d | wc -c | tr -d ' ')" "$enc_newline"
```

Expect `secret/newline-demo created`, then `exact: 8 bytes, encoded bGFiLXBhc3M=` and `with-newline: 9 bytes, encoded bGFiLXBhc3MK`. The extra byte is the newline, and the different final characters of the encoded strings are the only visible trace of it. Running the block a second time stops at the `create` step with an `AlreadyExists` error, because the Secret is already there.

The check reads the stored keys, not your files or your printout.

Explain why `with-newline` is one byte longer and how that would break a password check.
