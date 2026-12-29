# Apply the overlays

Apply both overlays with `kubectl apply -k`. Wait for `dev-web-app` in `development` and `prod-web-app` in `production` to finish rolling out. Check that the Services select the right Pods and that each container sees its own `ENV` and `DEBUG` values.

Save the name of the development Deployment to `$HOME/dev-deploy-name.txt`.

## Hint

Use `kubectl exec -n development deployment/dev-web-app -- printenv ENV DEBUG` to check the values in a running container.
