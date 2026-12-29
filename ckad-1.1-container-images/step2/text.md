# Compare tags and digests

A tag can move. A digest identifies the manifest content. When both appear, the digest selects the content and the tag can still affect the default pull policy.

Predict the default policy for each reference below. Use a server dry run in `images-lab` to see the defaults without pulling the images. Save the four lines in order to `$HOME/pull-defaults.txt`, with the image and policy separated by one space.

```bash
digest=sha256:25a0ee122bb000ec1286aa01f6dd34c8e01fb1a2c730e723398c513093cdc2c8
```

1. `nginx`
2. `nginx:alpine`
3. `nginx@$digest`
4. `nginx:latest@$digest`

## Hint

Use `kubectl run preview --image=nginx -n images-lab --dry-run=server` with `-o jsonpath='{.spec.containers[0].image}{" "}{.spec.containers[0].imagePullPolicy}{"\n"}'`.
