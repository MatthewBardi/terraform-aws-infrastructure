#------------------------------------------------------------------------------
# RDS Instance Outputs
#------------------------------------------------------------------------------
output "db_instance_id" {
  description = "RDS instance identifier"
  value       = aws_db_instance.main.id
}

output "db_instance_arn" {
  description = "RDS instance ARN"
  value       = aws_db_instance.main.arn
}

output "db_instance_endpoint" {
  description = "RDS instance endpoint"
  value       = aws_db_instance.main.endpoint
}

output "db_instance_address" {
  description = "RDS instance address"
  value       = aws_db_instance.main.address
}

output "db_instance_port" {
  description = "RDS instance port"
  value       = aws_db_instance.main.port
}

output "db_instance_name" {
  description = "Database name"
  value       = aws_db_instance.main.db_name
}

output "db_instance_username" {
  description = "Database username"
  value       = aws_db_instance.main.username
  sensitive   = true
}

output "db_instance_engine" {
  description = "RDS instance engine"
  value       = aws_db_instance.main.engine
}

output "db_instance_engine_version" {
  description = "RDS instance engine version"
  value       = aws_db_instance.main.engine_version_actual
}

output "db_instance_class" {
  description = "RDS instance class"
  value       = aws_db_instance.main.instance_class
}

output "db_instance_status" {
  description = "RDS instance status"
  value       = aws_db_instance.main.status
}

output "db_instance_allocated_storage" {
  description = "Amount of allocated storage"
  value       = aws_db_instance.main.allocated_storage
}

output "db_instance_max_allocated_storage" {
  description = "Maximum amount of allocated storage"
  value       = aws_db_instance.main.max_allocated_storage
}

output "db_instance_storage_type" {
  description = "RDS instance storage type"
  value       = aws_db_instance.main.storage_type
}

output "db_instance_storage_encrypted" {
  description = "Whether the RDS instance storage is encrypted"
  value       = aws_db_instance.main.storage_encrypted
}

output "db_instance_kms_key_id" {
  description = "KMS key ID used for storage encryption"
  value       = aws_db_instance.main.kms_key_id
}

output "db_instance_multi_az" {
  description = "Whether RDS instance is multi AZ enabled"
  value       = aws_db_instance.main.multi_az
}

output "db_instance_availability_zone" {
  description = "Availability zone of the RDS instance"
  value       = aws_db_instance.main.availability_zone
}

output "db_instance_publicly_accessible" {
  description = "Whether RDS instance is publicly accessible"
  value       = aws_db_instance.main.publicly_accessible
}

output "db_instance_backup_retention_period" {
  description = "Backup retention period"
  value       = aws_db_instance.main.backup_retention_period
}

output "db_instance_backup_window" {
  description = "Backup window"
  value       = aws_db_instance.main.backup_window
}

output "db_instance_maintenance_window" {
  description = "Maintenance window"
  value       = aws_db_instance.main.maintenance_window
}

#------------------------------------------------------------------------------
# Master User Secret Outputs (when using AWS Secrets Manager)
#------------------------------------------------------------------------------
output "db_master_user_secret_arn" {
  description = "ARN of the master user secret (when using AWS Secrets Manager)"
  value       = var.manage_master_user_password ? aws_db_instance.main.master_user_secret[0].secret_arn : null
}

output "db_master_user_secret_status" {
  description = "Status of the master user secret (when using AWS Secrets Manager)"
  value       = var.manage_master_user_password ? aws_db_instance.main.master_user_secret[0].secret_status : null
}

#------------------------------------------------------------------------------
# Random Password Outputs
#------------------------------------------------------------------------------
output "db_instance_password" {
  description = "Database password (only available when not using Secrets Manager)"
  value       = var.manage_master_user_password ? null : (var.create_random_password ? random_password.master_password[0].result : var.database_password)
  sensitive   = true
}

#------------------------------------------------------------------------------
# Security Group Outputs
#------------------------------------------------------------------------------
output "security_group_id" {
  description = "ID of the database security group"
  value       = aws_security_group.rds.id
}

output "security_group_arn" {
  description = "ARN of the database security group"
  value       = aws_security_group.rds.arn
}

output "security_group_name" {
  description = "Name of the database security group"
  value       = aws_security_group.rds.name
}

#------------------------------------------------------------------------------
# Subnet Group Outputs
#------------------------------------------------------------------------------
output "db_subnet_group_id" {
  description = "DB subnet group identifier"
  value       = var.create_db_subnet_group ? aws_db_subnet_group.main[0].id : var.db_subnet_group_name
}

output "db_subnet_group_arn" {
  description = "DB subnet group ARN"
  value       = var.create_db_subnet_group ? aws_db_subnet_group.main[0].arn : null
}

output "db_subnet_group_name" {
  description = "DB subnet group name"
  value       = var.create_db_subnet_group ? aws_db_subnet_group.main[0].name : var.db_subnet_group_name
}

#------------------------------------------------------------------------------
# Parameter Group Outputs
#------------------------------------------------------------------------------
output "db_parameter_group_id" {
  description = "DB parameter group identifier"
  value       = var.parameter_group_name != "" ? var.parameter_group_name : aws_db_parameter_group.main[0].id
}

output "db_parameter_group_arn" {
  description = "DB parameter group ARN"
  value       = var.parameter_group_name != "" ? null : aws_db_parameter_group.main[0].arn
}

output "db_parameter_group_name" {
  description = "DB parameter group name"
  value       = var.parameter_group_name != "" ? var.parameter_group_name : aws_db_parameter_group.main[0].name
}

#------------------------------------------------------------------------------
# KMS Key Outputs
#------------------------------------------------------------------------------
output "kms_key_id" {
  description = "KMS key ID used for encryption"
  value       = var.storage_encrypted && var.kms_key_id == "" ? aws_kms_key.rds[0].key_id : var.kms_key_id
}

output "kms_key_arn" {
  description = "KMS key ARN used for encryption"
  value       = var.storage_encrypted && var.kms_key_id == "" ? aws_kms_key.rds[0].arn : null
}

output "kms_alias_arn" {
  description = "KMS alias ARN"
  value       = var.storage_encrypted && var.kms_key_id == "" ? aws_kms_alias.rds[0].arn : null
}

output "kms_alias_name" {
  description = "KMS alias name"
  value       = var.storage_encrypted && var.kms_key_id == "" ? aws_kms_alias.rds[0].name : null
}

#------------------------------------------------------------------------------
# CloudWatch Log Group Outputs
#------------------------------------------------------------------------------
output "cloudwatch_log_groups" {
  description = "Map of CloudWatch log groups created for database logs"
  value = var.create_cloudwatch_log_group ? {
    for log_type in local.final_logs_exports :
    log_type => {
      name = aws_cloudwatch_log_group.rds[log_type].name
      arn  = aws_cloudwatch_log_group.rds[log_type].arn
    }
  } : {}
}

#------------------------------------------------------------------------------
# Monitoring Role Outputs
#------------------------------------------------------------------------------
output "enhanced_monitoring_role_arn" {
  description = "ARN of the enhanced monitoring IAM role"
  value       = var.create_monitoring_role && local.final_monitoring_interval > 0 ? aws_iam_role.enhanced_monitoring[0].arn : var.monitoring_role_arn
}

output "enhanced_monitoring_role_name" {
  description = "Name of the enhanced monitoring IAM role"
  value       = var.create_monitoring_role && local.final_monitoring_interval > 0 ? aws_iam_role.enhanced_monitoring[0].name : null
}

#------------------------------------------------------------------------------
# CloudWatch Alarm Outputs
#------------------------------------------------------------------------------
output "cloudwatch_alarm_cpu_id" {
  description = "ID of the CPU utilization CloudWatch alarm"
  value       = aws_cloudwatch_metric_alarm.database_cpu.id
}

output "cloudwatch_alarm_cpu_arn" {
  description = "ARN of the CPU utilization CloudWatch alarm"
  value       = aws_cloudwatch_metric_alarm.database_cpu.arn
}

output "cloudwatch_alarm_connections_id" {
  description = "ID of the database connections CloudWatch alarm"
  value       = aws_cloudwatch_metric_alarm.database_connections.id
}

output "cloudwatch_alarm_connections_arn" {
  description = "ARN of the database connections CloudWatch alarm"
  value       = aws_cloudwatch_metric_alarm.database_connections.arn
}

output "cloudwatch_alarm_freeable_memory_id" {
  description = "ID of the freeable memory CloudWatch alarm"
  value       = aws_cloudwatch_metric_alarm.database_freeable_memory.id
}

output "cloudwatch_alarm_freeable_memory_arn" {
  description = "ARN of the freeable memory CloudWatch alarm"
  value       = aws_cloudwatch_metric_alarm.database_freeable_memory.arn
}

output "cloudwatch_alarm_free_storage_space_id" {
  description = "ID of the free storage space CloudWatch alarm"
  value       = aws_cloudwatch_metric_alarm.database_free_storage_space.id
}

output "cloudwatch_alarm_free_storage_space_arn" {
  description = "ARN of the free storage space CloudWatch alarm"
  value       = aws_cloudwatch_metric_alarm.database_free_storage_space.arn
}

#------------------------------------------------------------------------------
# Connection Information
#------------------------------------------------------------------------------
output "db_connection_info" {
  description = "Database connection information"
  value = {
    endpoint = aws_db_instance.main.endpoint
    address  = aws_db_instance.main.address
    port     = aws_db_instance.main.port
    database = aws_db_instance.main.db_name
    username = aws_db_instance.main.username
    engine   = aws_db_instance.main.engine
  }
  sensitive = true
}

output "db_connection_string" {
  description = "Database connection string (without password)"
  value = var.engine == "postgres" ? (
    "postgresql://${aws_db_instance.main.username}@${aws_db_instance.main.endpoint}:${aws_db_instance.main.port}/${aws_db_instance.main.db_name}"
  ) : (
    "${var.engine}://${aws_db_instance.main.username}@${aws_db_instance.main.endpoint}:${aws_db_instance.main.port}/${aws_db_instance.main.db_name}"
  )
  sensitive = true
}

#------------------------------------------------------------------------------
# Database Configuration Summary
#------------------------------------------------------------------------------
output "db_instance_configuration" {
  description = "Summary of database configuration"
  value = {
    environment                       = var.environment
    engine                           = var.engine
    engine_version                   = aws_db_instance.main.engine_version_actual
    instance_class                   = local.final_instance_class
    allocated_storage               = local.final_allocated_storage
    max_allocated_storage           = local.final_max_allocated_storage
    storage_type                    = var.storage_type
    storage_encrypted               = var.storage_encrypted
    multi_az                        = local.final_multi_az
    backup_retention_period         = local.final_backup_retention_period
    deletion_protection             = local.final_deletion_protection
    performance_insights_enabled    = local.final_performance_insights_enabled
    enhanced_monitoring_enabled     = local.final_monitoring_interval > 0
    publicly_accessible             = var.publicly_accessible
    auto_minor_version_upgrade      = var.auto_minor_version_upgrade
    cloudwatch_logs_exports         = local.final_logs_exports
    secrets_manager_enabled         = var.manage_master_user_password
  }
}

#------------------------------------------------------------------------------
# Environment-Specific Configuration Applied
#------------------------------------------------------------------------------
output "environment_specific_config" {
  description = "Environment-specific configuration that was applied"
  value = {
    environment                     = var.environment
    instance_class_applied         = local.final_instance_class
    allocated_storage_applied      = local.final_allocated_storage
    max_allocated_storage_applied  = local.final_max_allocated_storage
    multi_az_applied              = local.final_multi_az
    backup_retention_applied      = local.final_backup_retention_period
    deletion_protection_applied   = local.final_deletion_protection
    performance_insights_applied  = local.final_performance_insights_enabled
    monitoring_interval_applied   = local.final_monitoring_interval
    skip_final_snapshot_applied   = local.final_skip_final_snapshot
  }
}

#------------------------------------------------------------------------------
# Engine-Specific Configuration Applied
#------------------------------------------------------------------------------
output "engine_specific_config" {
  description = "Engine-specific configuration that was applied"
  value = {
    engine                 = var.engine
    port_applied          = local.final_port
    engine_version_applied = local.final_engine_version
    family                = local.engine_config[var.engine].family
    logs_exports_applied  = local.final_logs_exports
  }
}