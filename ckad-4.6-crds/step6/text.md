# Delete the CRDs and verify the API is gone

Finish the BackupPolicy drill by deleting its CRD. Then list the two Websites, delete their shared CRD, and ask the API server for `my-blog` at its old URL. Predict the response.

```bash
cdlab delete crd backuppolicies.drill.example.com --timeout=90s
```

```bash
cdlab discovery drill.example.com ''
```

```bash
sites=$(cdlab get websites -o name) &&
  grep -Fxq 'website.example.com/my-blog' <<<"$sites" &&
  grep -Fxq 'website.example.com/my-shop' <<<"$sites" &&
  printf '%s\n' "$sites"
```

```bash
cdlab delete crd websites.example.com --timeout=90s
```

```bash
cdlab discovery example.com ''
```

```bash
cdlab refuse '(NotFound): the server could not find the requested resource' \
  get --raw /apis/example.com/v1/namespaces/crd-lab/websites/my-blog
```

The CRD cleanup finalizer removes the instances before the CRD disappears. A missing discovery entry and a server `NotFound` from the old URL confirm the API is gone. The earlier list proves that both objects existed, which a `NotFound` by itself cannot show.

The exact server diagnostic is the one returned by kind 1.37. If the hosted API returns a different error, inspect the whole response before drawing a conclusion.
