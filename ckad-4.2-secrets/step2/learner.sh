#!/bin/bash
# expect-exit: 0
# expect-output: ^secret/newline-demo created$
# expect-output: ^exact: 8 bytes, encoded bGFiLXBhc3M=$
# expect-output: ^with-newline: 9 bytes, encoded bGFiLXBhc3MK$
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
