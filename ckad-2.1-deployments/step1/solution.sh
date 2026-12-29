#!/bin/bash
set -euo pipefail
kubectl create deployment webapp -n ckad-deployments --image=nginx:1.30.9-alpine --replicas=2
kubectl rollout status deployment/webapp -n ckad-deployments --timeout=90s
kubectl rollout history deployment/webapp -n ckad-deployments
kubectl get deployment webapp -n ckad-deployments -o jsonpath='{.status.readyReplicas}{"\n"}' > "$HOME/ready-replicas.txt"
kubectl scale deployment/webapp -n ckad-deployments --replicas=5
kubectl rollout status deployment/webapp -n ckad-deployments --timeout=90s
kubectl rollout history deployment/webapp -n ckad-deployments
kubectl get deployment webapp -n ckad-deployments -o jsonpath='{.status.readyReplicas}{"\n"}' >> "$HOME/ready-replicas.txt"
