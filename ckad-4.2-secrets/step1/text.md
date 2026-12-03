# Create a Secret and compare its encoded and decoded values

Create a generic Secret with two placeholder values, look at its structure, then read one key encoded and decoded. The decode line stores the `kubectl` output first, so a failed `get` stops the chain instead of decoding nothing.

```bash
kd-sec create secret generic app-secret \
  --from-literal=api-key='lab-api-key-placeholder' \
  --from-literal=db-password='lab-db-password-placeholder'
kd-sec get secret app-secret
kd-sec get secret app-secret -o go-template='{{range $k, $v := .data}}{{$k}}{{"\n"}}{{end}}'
kd-sec get secret app-secret -o jsonpath='{.data.api-key}{"\n"}'
enc=$(kd-sec get secret app-secret -o jsonpath='{.data.api-key}') && printf '%s' "$enc" | base64 -d && echo
```

Expect `secret/app-secret created`, a table row `app-secret   Opaque   2      <age>`, the key names `api-key` and `db-password`, the encoded value `bGFiLWFwaS1rZXktcGxhY2Vob2xkZXI=`, and the decoded value `lab-api-key-placeholder`.

The check decodes both stored keys itself and compares every byte with the placeholders, so a value with an extra character fails.

Record the encoded and decoded forms of `api-key`. Base64 is an encoding anyone can reverse, not encryption.
