# Roll back to revision 1

Inspect the history of `web` in `helm-lab` and roll back to revision 1. Wait for `web-nginx` to finish rolling out. Check the stored values, Service and ready replicas.

The rollback creates revision 3 with the two replicas and `ClusterIP` Service from revision 1.

## Hint

Use `helm rollback web 1 -n helm-lab` and inspect `helm history web -n helm-lab --show-rollback-revision`.
