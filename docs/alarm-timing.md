# Alarm timing: how the enforcer heartbeat's delay was measured

The `...-bedrock-cost-limit-enforcer-not-running` alarm treats missing data as missing and notifies on the move to `INSUFFICIENT_DATA`. CloudWatch makes that move only once **every** datapoint in the alarm's evaluation range is missing. AWS documents that the range is wider than `evaluation_periods`, but not by how much.

## What was measured

On Dec 18, 2026, the evaluation range for a 1-period alarm (`evaluation_periods = 1`, `treat_missing_data = "missing"`, sliding window) was **3 periods**. It was the same at 5, 15, 30 and 60 minute periods, and is assumed the same for periods in between.

The module relies on this number:
- `local.cost_heartbeat_notify_minutes = 3 * period / 60` is the delay stated in the alarm description and in the `cost_enforcer_heartbeat_settings` output.
- The heartbeat period is `max(5 minutes, cost_check_interval_minutes)`, so the range always holds about 3 scheduled runs, and one missed run never notifies.

If AWS changes this behaviour, the stated delay becomes wrong without warning. **Checklist H12** (the stopped-enforcer test) is the live check: if the notification arrives much later than `notify_after_minutes` plus a few minutes, re-measure.

## How to re-measure (about 10 minutes, no effect on the deployment)

Use any account where you can write CloudWatch data. Nothing here touches the governance resources.

1. In a test namespace (for example `HeartbeatLookbackTest`), publish one datapoint (`Value = 1`) every 5 minutes for the last 6 hours on several metrics. Stop each metric's series at a different age, for example last datapoint 8, 12, 14, 17 and 22 minutes ago for a 5-minute period. `put-metric-data` accepts timestamps up to two weeks in the past.
2. Create one alarm per metric with the heartbeat's settings: `Sum`, the period under test, `evaluation_periods = 1`, `LessThanThreshold 1`, `treat_missing_data = missing`, and `--no-actions-enabled`.
3. After 2–4 minutes, read the states with `aws cloudwatch describe-alarms`. Alarms whose last datapoint is inside the range show `OK`; older ones show `INSUFFICIENT_DATA`. The boundary is the range.
4. Repeat for the other periods you care about, then delete the alarms. The test metric data can't be deleted; CloudWatch expires it.

If the range has changed, update the factor in `cost_heartbeat_notify_minutes`, this page, the README and the CHANGELOG.
