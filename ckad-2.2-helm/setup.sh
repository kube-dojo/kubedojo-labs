#!/bin/bash
set -euo pipefail
echo "Waiting for Kubernetes cluster to be ready..."
if ! kubectl wait --for=condition=Ready node --all --timeout=90s; then
  echo "Lab setup stopped because the Kubernetes nodes did not become Ready." >&2
  exit 1
fi

_seed_k_bashrc() {
  local home line
  for home in /root /home/ubuntu; do
    [ -d "$home" ] || continue
    touch "$home/.bashrc"
    for line in "$@"; do
      grep -qxF "$line" "$home/.bashrc" 2>/dev/null || echo "$line" >> "$home/.bashrc"
    done
  done
}
_seed_k_bashrc \
  'alias k=kubectl' \
  'complete -o default -F __start_kubectl k'

kubectl create namespace helm-lab --dry-run=client -o yaml | kubectl apply -f -

if [[ $(helm version --template '{{.Version}}' 2>/dev/null || true) != v4.3.3 ]]; then
  case "$(uname -m)" in
    x86_64) arch=amd64; sha=6cdf79e68da335e67f615c89c9ff090ff4733dbfef5ee8fd5f93ffbdd7460656 ;;
    aarch64|arm64) arch=arm64; sha=4df87b2eb63600185b960efb3eb16524e4cc50a0165555943639fae4ca462637 ;;
    *) echo "Helm v4.3.3 requires an amd64 or arm64 Linux lab." >&2; exit 1 ;;
  esac
  work=$(mktemp -d)
  trap 'rm -r -- "$work"' EXIT
  archive="helm-v4.3.3-linux-$arch.tar.gz"
  curl -fsSL --max-time 60 "https://get.helm.sh/$archive" -o "$work/$archive"
  printf '%s  %s\n' "$sha" "$work/$archive" | sha256sum -c -
  tar -xzf "$work/$archive" -C "$work" "linux-$arch/helm"
  install -m 755 "$work/linux-$arch/helm" /usr/local/bin/helm
  hash -r
fi
if [[ $(helm version --template '{{.Version}}') != v4.3.3 ]]; then
  echo "The active Helm binary must be v4.3.3." >&2
  exit 1
fi

# The repository's kind runner copies the scenario and its driver to these paths.
if [[ ${BASH_SOURCE[0]:-} == /scenario/setup.sh && -f /opt/harness/run-steps.py ]]; then
  bash /scenario/ci-negative.sh
fi

echo "Cluster is ready!"
