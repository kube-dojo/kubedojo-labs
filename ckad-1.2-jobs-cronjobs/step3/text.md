# Trigger a scheduled cleanup manually

Create CronJob `hourly-cleanup` in `jobs-lab` with schedule `0 * * * *` and a successful Job history limit of three. Use `busybox:1.36` with this command.

```sh
sh -c 'echo "Cleanup at $(date)"'
```

Save the schedule to `$HOME/cron-schedule.txt`. Create `manual-cleanup` from the CronJob, wait for completion and inspect the timestamp and owner reference. This tests the template immediately.

## Hint

Use `kubectl create job manual-cleanup --from=cronjob/hourly-cleanup -n jobs-lab`. Keep the command single-quoted when creating the CronJob so each Pod computes its timestamp.
