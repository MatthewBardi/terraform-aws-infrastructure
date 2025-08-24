# Get current AWS region and account ID
data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

# Get availability zones
data "aws_availability_zones" "available" {
  state = "available"
}

# Local values for consistent naming and tagging
locals {
  name_prefix = "${var.project_name}-${var.environment}"
  
  common_tags = merge(
    var.tags,
    {
      Environment = var.environment
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Module      = "database"
    }
  )

  # Environment-specific configurations
  environment_config = {
    dev = {
      instance_class                = "db.t3.micro"
      allocated_storage            = 20
      max_allocated_storage        = 50
      multi_az                     = false
      backup_retention_period      = 3
      deletion_protection          = false
      performance_insights_enabled = false
      monitoring_interval          = 0
      skip_final_snapshot         = true
    }
    staging = {
      instance_class                = "db.t3.small"
      allocated_storage            = 50
      max_allocated_storage        = 100
      multi_az                     = false
      backup_retention_period      = 7
      deletion_protection          = false
      performance_insights_enabled = true
      monitoring_interval          = 60
      skip_final_snapshot         = false
    }
    prod = {
      instance_class                = "db.t3.medium"
      allocated_storage            = 100
      max_allocated_storage        = 1000
      multi_az                     = true
      backup_retention_period      = 30
      deletion_protection          = true
      performance_insights_enabled = true
      monitoring_interval          = 60
      skip_final_snapshot         = false
    }
  }

  # Use environment-specific values or fallback to variables
  final_instance_class                = lookup(local.environment_config[var.environment], "instance_class", var.instance_class)
  final_allocated_storage            = lookup(local.environment_config[var.environment], "allocated_storage", var.allocated_storage)
  final_max_allocated_storage        = lookup(local.environment_config[var.environment], "max_allocated_storage", var.max_allocated_storage)
  final_multi_az                     = lookup(local.environment_config[var.environment], "multi_az", var.multi_az)
  final_backup_retention_period      = lookup(local.environment_config[var.environment], "backup_retention_period", var.backup_retention_period)
  final_deletion_protection          = lookup(local.environment_config[var.environment], "deletion_protection", var.deletion_protection)
  final_performance_insights_enabled = lookup(local.environment_config[var.environment], "performance_insights_enabled", var.performance_insights_enabled)
  final_monitoring_interval          = lookup(local.environment_config[var.environment], "monitoring_interval", var.monitoring_interval)
  final_skip_final_snapshot         = lookup(local.environment_config[var.environment], "skip_final_snapshot", var.skip_final_snapshot)

  # Engine-specific configurations
  engine_config = {
    postgres = {
      default_port           = 5432
      default_engine_version = "15.4"
      family                = "postgres15"
      logs_exports          = ["postgresql"]
    }
    mysql = {
      default_port           = 3306
      default_engine_version = "8.0.35"
      family                = "mysql8.0"
      logs_exports          = ["error", "general", "slow-query"]
    }
    mariadb = {
      default_port           = 3306
      default_engine_version = "10.11.5"
      family                = "mariadb10.11"
      logs_exports          = ["error", "general", "slow-query"]
    }
  }

  # Final engine configurations
  final_port            = coalesce(var.port, local.engine_config[var.engine].default_port)
  final_engine_version  = var.engine_version != "" ? var.engine_version : local.engine_config[var.engine].default_engine_version
  final_logs_exports    = length(var.enabled_cloudwatch_logs_exports) > 0 ? var.enabled_cloudwatch_logs_exports : local.engine_config[var.engine].logs_exports
}

#------------------------------------------------------------------------------
# Random Password Generation
#------------------------------------------------------------------------------
resource "random_password" "master_password" {
  count = var.create_random_password && !var.manage_master_user_password ? 1 : 0

  length  = var.random_password_length
  special = true
}

#------------------------------------------------------------------------------
# KMS Key for RDS Encryption
#------------------------------------------------------------------------------
resource "aws_kms_key" "rds" {
  count = var.storage_encrypted && var.kms_key_id == "" ? 1 : 0

  description             = "KMS key for RDS encryption - ${local.name_prefix}"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-rds-kms-key"
    }
  )
}

resource "aws_kms_alias" "rds" {
  count = var.storage_encrypted && var.kms_key_id == "" ? 1 : 0

  name          = "alias/${local.name_prefix}-rds"
  target_key_id = aws_kms_key.rds[0].key_id
}

#------------------------------------------------------------------------------
# DB Subnet Group
#------------------------------------------------------------------------------
resource "aws_db_subnet_group" "main" {
  count = var.create_db_subnet_group ? 1 : 0

  name       = var.db_subnet_group_name != "" ? var.db_subnet_group_name : "${local.name_prefix}-db-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-db-subnet-group"
    }
  )
}

#------------------------------------------------------------------------------
# DB Parameter Group
#------------------------------------------------------------------------------
resource "aws_db_parameter_group" "main" {
  count = var.parameter_group_name == "" ? 1 : 0

  family = local.engine_config[var.engine].family
  name   = "${local.name_prefix}-db-params"

  # PostgreSQL-specific parameters
  dynamic "parameter" {
    for_each = var.engine == "postgres" ? [1] : []
    content {
      name  = "log_statement"
      value = "all"
    }
  }

  dynamic "parameter" {
    for_each = var.engine == "postgres" ? [1] : []
    content {
      name  = "log_min_duration_statement"
      value = "1000"
    }
  }

  dynamic "parameter" {
    for_each = var.engine == "postgres" ? [1] : []
    content {
      name  = "shared_preload_libraries"
      value = "pg_stat_statements"
    }
  }

  # MySQL-specific parameters
  dynamic "parameter" {
    for_each = contains(["mysql", "mariadb"], var.engine) ? [1] : []
    content {
      name  = "slow_query_log"
      value = "1"
    }
  }

  dynamic "parameter" {
    for_each = contains(["mysql", "mariadb"], var.engine) ? [1] : []
    content {
      name  = "long_query_time"
      value = "2"
    }
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-db-params"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

#------------------------------------------------------------------------------
# Security Group for RDS
#------------------------------------------------------------------------------
resource "aws_security_group" "rds" {
  name_prefix = "${local.name_prefix}-rds-sg"
  vpc_id      = var.vpc_id

  # Database access from allowed security groups
  dynamic "ingress" {
    for_each = var.allowed_security_group_ids
    content {
      from_port       = local.final_port
      to_port         = local.final_port
      protocol        = "tcp"
      security_groups = [ingress.value]
      description     = "Database access from security group ${ingress.value}"
    }
  }

  # Database access from allowed CIDRs
  ingress {
    from_port   = local.final_port
    to_port     = local.final_port
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidrs
    description = "Database access from allowed CIDRs"
  }

  # No outbound rules needed for RDS
  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-rds-sg"
      Type = "Database"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

#------------------------------------------------------------------------------
# CloudWatch Log Groups
#------------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "rds" {
  for_each = var.create_cloudwatch_log_group ? toset(local.final_logs_exports) : []

  name              = "/aws/rds/instance/${local.name_prefix}/${each.key}"
  retention_in_days = var.cloudwatch_log_group_retention_in_days

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-rds-log-${each.key}"
    }
  )
}

#------------------------------------------------------------------------------
# Enhanced Monitoring IAM Role
#------------------------------------------------------------------------------
resource "aws_iam_role" "enhanced_monitoring" {
  count = var.create_monitoring_role && local.final_monitoring_interval > 0 ? 1 : 0

  name = "${local.name_prefix}-rds-enhanced-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "enhanced_monitoring" {
  count = var.create_monitoring_role && local.final_monitoring_interval > 0 ? 1 : 0

  role       = aws_iam_role.enhanced_monitoring[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

#------------------------------------------------------------------------------
# RDS Instance
#------------------------------------------------------------------------------
resource "aws_db_instance" "main" {
  # Basic configuration
  identifier     = "${local.name_prefix}-db"
  engine         = var.engine
  engine_version = local.final_engine_version
  instance_class = local.final_instance_class

  # Database configuration
  allocated_storage     = local.final_allocated_storage
  max_allocated_storage = local.final_max_allocated_storage
  storage_type         = var.storage_type
  storage_encrypted    = var.storage_encrypted
  kms_key_id          = var.storage_encrypted ? (var.kms_key_id != "" ? var.kms_key_id : aws_kms_key.rds[0].arn) : null
  
  # IOPS and throughput for gp3 and io storage types
  iops               = var.iops
  storage_throughput = var.storage_throughput

  # Database name and credentials
  db_name  = var.database_name
  username = var.database_username
  
  # Password management
  manage_master_user_password = var.manage_master_user_password
  password                   = var.manage_master_user_password ? null : (
    var.create_random_password ? random_password.master_password[0].result : var.database_password
  )

  # Network configuration
  port                   = local.final_port
  publicly_accessible    = var.publicly_accessible
  vpc_security_group_ids = [aws_security_group.rds.id]
  db_subnet_group_name   = var.create_db_subnet_group ? aws_db_subnet_group.main[0].name : var.db_subnet_group_name
  
  # High availability
  multi_az               = local.final_multi_az
  availability_zone      = local.final_multi_az ? null : data.aws_availability_zones.available.names[0]

  # Backup configuration
  backup_retention_period = local.final_backup_retention_period
  backup_window          = var.backup_window
  copy_tags_to_snapshot  = var.copy_tags_to_snapshot
  delete_automated_backups = false

  # Maintenance
  maintenance_window         = var.maintenance_window
  auto_minor_version_upgrade = var.auto_minor_version_upgrade
  allow_major_version_upgrade = var.allow_major_version_upgrade
  apply_immediately          = var.apply_immediately

  # Deletion protection
  deletion_protection   = local.final_deletion_protection
  skip_final_snapshot  = local.final_skip_final_snapshot
  final_snapshot_identifier = local.final_skip_final_snapshot ? null : "${var.final_snapshot_identifier_prefix}-${local.name_prefix}-${formatdate("YYYY-MM-DD-hhmm", timestamp())}"

  # Monitoring and logging
  monitoring_interval = local.final_monitoring_interval
  monitoring_role_arn = local.final_monitoring_interval > 0 ? (
    var.monitoring_role_arn != "" ? var.monitoring_role_arn : (
      var.create_monitoring_role ? aws_iam_role.enhanced_monitoring[0].arn : null
    )
  ) : null

  performance_insights_enabled          = local.final_performance_insights_enabled
  performance_insights_retention_period = local.final_performance_insights_enabled ? var.performance_insights_retention_period : null
  enabled_cloudwatch_logs_exports       = local.final_logs_exports

  # Parameter and option groups
  parameter_group_name = var.parameter_group_name != "" ? var.parameter_group_name : aws_db_parameter_group.main[0].name
  option_group_name    = var.option_group_name

  # Restore configuration
  snapshot_identifier                = var.snapshot_identifier
  restore_to_point_in_time          = var.restore_to_point_in_time

  # Character sets and timezone
  timezone                    = var.timezone
  character_set_name         = var.character_set_name
  nchar_character_set_name   = var.nchar_character_set_name

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-db"
    }
  )

  depends_on = [
    aws_cloudwatch_log_group.rds,
    aws_iam_role_policy_attachment.enhanced_monitoring
  ]

  lifecycle {
    ignore_changes = [
      password,
      final_snapshot_identifier
    ]
  }
}

#------------------------------------------------------------------------------
# CloudWatch Alarms for Database Monitoring
#------------------------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "database_cpu" {
  alarm_name          = "${local.name_prefix}-rds-cpu-utilization"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = "300"
  statistic           = "Average"
  threshold           = "75"
  alarm_description   = "This metric monitors RDS CPU utilization"
  alarm_actions       = []

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.main.id
  }

  tags = local.common_tags
}

resource "aws_cloudwatch_metric_alarm" "database_connections" {
  alarm_name          = "${local.name_prefix}-rds-connection-count"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "DatabaseConnections"
  namespace           = "AWS/RDS"
  period              = "300"
  statistic           = "Average"
  threshold           = "80"
  alarm_description   = "This metric monitors RDS connection count"
  alarm_actions       = []

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.main.id
  }

  tags = local.common_tags
}

resource "aws_cloudwatch_metric_alarm" "database_freeable_memory" {
  alarm_name          = "${local.name_prefix}-rds-freeable-memory"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "FreeableMemory"
  namespace           = "AWS/RDS"
  period              = "300"
  statistic           = "Average"
  threshold           = "134217728"  # 128 MB in bytes
  alarm_description   = "This metric monitors RDS freeable memory"
  alarm_actions       = []

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.main.id
  }

  tags = local.common_tags
}

resource "aws_cloudwatch_metric_alarm" "database_free_storage_space" {
  alarm_name          = "${local.name_prefix}-rds-free-storage-space"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "FreeStorageSpace"
  namespace           = "AWS/RDS"
  period              = "300"
  statistic           = "Average"
  threshold           = "2147483648"  # 2 GB in bytes
  alarm_description   = "This metric monitors RDS free storage space"
  alarm_actions       = []

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.main.id
  }

  tags = local.common_tags
}