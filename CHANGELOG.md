# Changelog

Earlier releases are described in their Git tags and GitHub releases.

## v2.1.0 (unreleased)

Cuts alarm email noise. A fresh deployment now sends no email, and normal usage no longer flips the anomaly alarms. The alarms still report a stopped or failing enforcer, cost alerts and limits, and token spikes.

### Changed (behaviour)

- **"Back to OK" notifications are off by default.** New variable `notify_on_ok` (default `false`) controls `ok_actions` on every alarm. Before, every alarm emailed on OK, so the first deploy emailed once per cost alarm as each moved from `INSUFFICIENT_DATA` to OK. Set `notify_on_ok = true` to keep the old behaviour.
- **The enforcer heartbeat no longer fires at deploy.** `...-bedrock-cost-limit-enforcer-not-running` now uses `treat_missing_data = "missing"` and notifies on the transition to `INSUFFICIENT_DATA` (`insufficient_data_actions`). A stopped enforcer (rule disabled, target removed, function deleted) still notifies, now in state `INSUFFICIENT_DATA` rather than `ALARM`; the alarm description says what that means. The heartbeat can only report a stop after the enforcer has run at least once: after a fresh deploy, confirm it reaches OK (checklist H11). Before, `breaching` put the alarm in `ALARM` for the few minutes before the first run.
- **The heartbeat period is now `max(5 minutes, cost_check_interval_minutes)`** instead of `max(15 minutes, 2 × interval)`. With missing data treated as missing, CloudWatch reports a stop once every datapoint in a 3-period range is missing (measured; AWS does not publish the number). So a stop is reported about 3 periods after the last successful run: 15 minutes at the default 5-minute interval (was 45), 45 minutes at a 15-minute interval (was 90). A single missed run still never notifies. The alarm description states the time for each deployment. How the range was measured, and how to re-check it: [docs/alarm-timing.md](docs/alarm-timing.md).
- **Anomaly alarms are less sensitive.** The band is now 3 standard deviations instead of 2 (`anomaly_band_stddev`, default `3`). The number of breaching hourly periods out of 3 is configurable (`anomaly_datapoints_to_alarm`, default `2`, unchanged).

### Added

- Variables `notify_on_ok`, `anomaly_band_stddev`, `anomaly_datapoints_to_alarm` (module and root).
- Variable `anomaly_alarm_metrics` (default both `InputTokenCount` and `OutputTokenCount`, unchanged): choose which token metrics get anomaly alarms, or `[]` for none. Dropping a metric deletes those alarms on the next apply. For Claude Code, cache tokens are usually most of the cost, and these alarms don't watch them.
- Outputs `alarm_notification_settings` (actions and missing-data treatment for every alarm) and `anomaly_alarm_settings` (band expression and evaluation settings).

### Unchanged

- Daily cost limits are still estimate-and-alert only: blocking is not available in v2.1.0. Keep `enforce_daily_cost_limits = false`.

### Upgrading

- In-place update of existing alarms; nothing is created or destroyed with the defaults. No IAM or bootstrap change is needed for this part.
- If you relied on OK emails, set `notify_on_ok = true`.
- **If the alarm topic feeds an incident tool that resolves on OK** (for example PagerDuty, Opsgenie, or Slack through AWS Chatbot), set `notify_on_ok = true`. Without OK notifications, incidents opened by an alarm are not closed automatically when it recovers.
- "A fresh deployment sends no email" assumes CloudWatch does not run `insufficient_data_actions` for the state an alarm is created in. Upgrades are unaffected either way: updating an alarm keeps its state.
- Anyone filtering alert email on the word `ALARM` should also match `INSUFFICIENT_DATA` for the heartbeat alarm.
- The anomaly model keeps its training history; only the band width changes.

Also in this release, from earlier merges: the child bootstrap's optional read-only `BedrockGovernanceReader` role for plans (#11).
