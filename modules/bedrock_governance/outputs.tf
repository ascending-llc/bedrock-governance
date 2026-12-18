output "inference_profile_arns" {
  description = "Map of model source name to Bedrock inference profile ARN."
  value       = { for key, profile in aws_bedrock_inference_profile.this : key => profile.arn }
}

output "inference_profile_ids" {
  description = "Map of model source name to Bedrock inference profile ID (the CloudWatch ModelId dimension value)."
  value       = { for key, profile in aws_bedrock_inference_profile.this : key => profile.id }
}

output "anomaly_alarm_metric_model_ids" {
  description = "ModelId dimension value watched by each anomaly alarm."
  value = {
    for key, alarm in aws_cloudwatch_metric_alarm.bedrock_anomaly :
    key => one([for q in alarm.metric_query : q.metric[0].dimensions["ModelId"] if q.id == "m1"])
  }
}

output "cloudtrail_name" {
  description = "CloudTrail trail name for child deployments."
  value       = try(aws_cloudtrail.bedrock[0].name, null)
}

output "cloudtrail_bucket_name" {
  description = "CloudTrail bucket name for child deployments."
  value       = try(aws_s3_bucket.bedrock_audit[0].bucket, null)
}

output "anomaly_alarm_names" {
  description = "Map of anomaly alarm key to alarm name."
  value       = { for key, alarm in aws_cloudwatch_metric_alarm.bedrock_anomaly : key => alarm.alarm_name }
}

output "anomaly_alarm_actions" {
  description = "Notification actions configured for each anomaly alarm."
  value       = { for key, alarm in aws_cloudwatch_metric_alarm.bedrock_anomaly : key => alarm.alarm_actions }
}

output "anomaly_alarm_settings" {
  description = "Anomaly band expression and evaluation settings for each anomaly alarm."
  value = {
    for key, alarm in aws_cloudwatch_metric_alarm.bedrock_anomaly : key => {
      band_expression     = one([for q in alarm.metric_query : q.expression if q.id == "ad1"])
      evaluation_periods  = alarm.evaluation_periods
      datapoints_to_alarm = alarm.datapoints_to_alarm
    }
  }
}

output "cost_enforcer_heartbeat_settings" {
  description = "Heartbeat alarm period and how long after the enforcer's last run a stop is reported. Null when no profile sets pricing."
  value = local.cost_control_enabled ? {
    period_seconds       = aws_cloudwatch_metric_alarm.cost_enforcer_heartbeat[0].period
    evaluation_periods   = aws_cloudwatch_metric_alarm.cost_enforcer_heartbeat[0].evaluation_periods
    notify_after_minutes = local.cost_heartbeat_notify_minutes
  } : null
}

output "alarm_notification_settings" {
  description = "Notification actions and missing-data treatment for every alarm the module creates, keyed by alarm name."
  value = {
    for alarm in concat(
      values(aws_cloudwatch_metric_alarm.bedrock_anomaly),
      values(aws_cloudwatch_metric_alarm.cost_alert),
      values(aws_cloudwatch_metric_alarm.cost_limit),
      aws_cloudwatch_metric_alarm.cost_enforcer_heartbeat,
      aws_cloudwatch_metric_alarm.cost_enforcer_errors,
      ) : alarm.alarm_name => {
      alarm_actions             = sort(coalesce(alarm.alarm_actions, toset([])))
      ok_actions                = sort(coalesce(alarm.ok_actions, toset([])))
      insufficient_data_actions = sort(coalesce(alarm.insufficient_data_actions, toset([])))
      treat_missing_data        = alarm.treat_missing_data
    }
  }
}

output "scp_policy_id" {
  description = "Organizations SCP ID for management deployments."
  value       = try(aws_organizations_policy.bedrock_approved_models[0].id, null)
}

output "scp_policy_attachment_target_ids" {
  description = "Organization account/OU IDs to which the SCP is attached."
  value       = [for attachment in values(aws_organizations_policy_attachment.bedrock_approved_models) : attachment.target_id]
}

output "identity_center_bedrock_inference_policy_json" {
  description = "Identity-based inference policy JSON for review and attachment to the customer's existing IAM Identity Center permission set."
  value       = local.identity_center_bedrock_inference_policy_json
}

output "bedrock_approved_models_scp_json" {
  description = "Rendered Organizations SCP document for review and policy tests."
  value       = try(aws_organizations_policy.bedrock_approved_models[0].content, null)
}

output "inference_profile_tags" {
  description = "Tags applied to each provisioned application inference profile."
  value       = { for key, profile in aws_bedrock_inference_profile.this : key => profile.tags }
}

output "anomaly_alarm_tags" {
  description = "Tags applied to each CloudWatch anomaly alarm."
  value       = { for key, alarm in aws_cloudwatch_metric_alarm.bedrock_anomaly : key => alarm.tags }
}

output "audit_bucket_tags" {
  description = "Tags applied to the audit bucket in child deployments."
  value       = try(aws_s3_bucket.bedrock_audit[0].tags, {})
}

output "cost_allocation_tag_status" {
  description = "Status of cost allocation tag activation managed by the management state."
  value       = { for key, tag in aws_ce_cost_allocation_tag.this : key => tag.status }
}

output "cloudtrail_advanced_event_selectors" {
  description = "Advanced CloudTrail event selectors configured for the child trail."
  value       = local.cloudtrail_advanced_event_selectors
}

output "audit_log_expiration_days" {
  description = "Retention (days) applied to CloudTrail log objects in the child audit bucket."
  value       = local.is_child ? var.audit_log_retention_days : null
}

output "cost_limit_block_policy_arn" {
  description = "ARN of the managed policy that denies invoking profiles over their daily limit (blocking is not yet available, as of v2.1.0; see README). Null when no profile sets daily_cost_limit_usd."
  value       = try(aws_iam_policy.cost_limit_block[0].arn, null)
}

output "cost_limit_block_policy_name" {
  description = "Name of the cost-limit block policy. Once blocking is available (not yet, as of v2.1.0), reference it (path /) as a customer managed policy in dedicated, Bedrock-only permission sets."
  value       = try(aws_iam_policy.cost_limit_block[0].name, null)
}

output "cost_enforcer_function_name" {
  description = "Name of the cost limit enforcer Lambda function. Null when no profile sets pricing."
  value       = try(aws_lambda_function.cost_enforcer[0].function_name, null)
}

output "cost_enforcer_role_arn" {
  description = "Execution role the cost limit enforcer Lambda runs as (the bootstrap-created role passed in cost_enforcer_role_arn). Null when no profile sets pricing."
  value       = try(aws_lambda_function.cost_enforcer[0].role, null)
}

output "cost_alert_thresholds_usd" {
  description = "Estimated daily cost (USD) at which each profile's cost alert fires."
  value       = { for key, value in local.cost_alert_thresholds : key => value }
}

output "cost_alert_alarm_names" {
  description = "Map of model source name to its daily cost alert alarm name."
  value       = { for key, alarm in aws_cloudwatch_metric_alarm.cost_alert : key => alarm.alarm_name }
}

output "cost_limit_alarm_names" {
  description = "Map of model source name to its daily cost limit alarm name."
  value       = { for key, alarm in aws_cloudwatch_metric_alarm.cost_limit : key => alarm.alarm_name }
}

output "cost_alert_alarm_actions" {
  description = "Notification actions configured for each cost alert alarm."
  value       = { for key, alarm in aws_cloudwatch_metric_alarm.cost_alert : key => alarm.alarm_actions }
}

output "cost_daily_limits_usd" {
  description = "Configured daily cost limit (USD) per profile."
  value       = { for key, model in local.cost_limit_models : key => model.daily_cost_limit_usd }
}
