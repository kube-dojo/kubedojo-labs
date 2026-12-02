# Create, default, and patch Websites

Create two sites. Predict the value Kubernetes will store for `my-shop.spec.replicas`, which is omitted from the manifest. List the objects by plural name, singular name, and short name to check the aliases and printer columns.

```bash
cdlab apply -f - <<'YAML'
apiVersion: example.com/v1
kind: Website
metadata:
  name: my-blog
spec:
  domain: blog.example.com
  replicas: 3
---
apiVersion: example.com/v1
kind: Website
metadata:
  name: my-shop
spec:
  domain: shop.example.com
YAML
```

```bash
cdlab get websites
```

```bash
cdlab get website
```

```bash
cdlab get ws
```

```bash
cdlab wait website/my-shop --for=jsonpath='{.spec.replicas}'=1 --timeout=30s
```

```bash
cdlab patch website my-blog --type=merge -p '{"spec":{"replicas":2}}'
```

```bash
cdlab wait website/my-blog --for=jsonpath='{.spec.replicas}'=2 --timeout=30s
```

```bash
cdlab wait website/my-blog --for=jsonpath='{.spec.domain}'=blog.example.com --timeout=10s
```

```bash
cdlab refuse 'application/strategic-merge-patch+json is not supported by example.com/v1, Kind=Website' \
  patch website my-blog -p '{"spec":{"replicas":4}}'
```

```bash
cdlab wait website/my-blog --for=jsonpath='{.spec.replicas}'=2 --timeout=10s
```

The API server defaulted `my-shop` to one replica. The JSON merge patch changed `my-blog` to two replicas and left its domain intact. The default patch type is strategic merge, which the API server rejects for custom resources. The last read confirms that this refusal left two replicas in storage. The kind 1.37 error lists JSON patch, JSON merge patch and server-side apply. Error wording and the list can differ by server version and feature gates.
