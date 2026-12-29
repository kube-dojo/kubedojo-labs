# Test persistence across Pod replacement

In `volumes-lab`, get the UID of `report-stack`. Use `web` to write the UID to both `/usr/share/nginx/html/sentinel.txt` and `/audit/sentinel.txt`.

Delete the Pod, wait for deletion and reapply `$HOME/report-stack.yaml`. Wait for the new Pod to become Ready. Verify that the scratch sentinel disappeared and the audit sentinel still contains the original UID. Save the new `/audit/runs.log` to `$HOME/persistent-output.txt`.

## Hint

Compare the last two `pod-uid=` lines with the sentinel and the current Pod UID. The PVC outlives the Pod and the `emptyDir` is recreated.
