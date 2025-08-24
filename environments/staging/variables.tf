#------------------------------------------------------------------------------
# General Configuration Variables
#------------------------------------------------------------------------------
variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-west-2"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "staging"
  
  validation {
    condition     = var.environment == "staging"
    error_message = "This configuration is specifically for the staging environment."
  }
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "terraform-demo"
  
  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "Project name must contain only lowercase letters, numbers, and hyphens."
  }
}

variable "owner" {
  description = "Owner of the resources"
  type        = string
  default     = "DevOps-Team"
}

#------------------------------------------------------------------------------
# Compute Configuration Variables
#------------------------------------------------------------------------------
variable "instance_type" {
  description = "EC2 instance type for web servers"
  type        = string
  default     = "t3.small"
  
  validation {
    condition = contains([
      "t3.micro", "t3.small", "t3.medium", "t3.large",
      "t2.small", "t2.medium", "m5.large"
    ], var.instance_type)
    error_message = "Instance type must be appropriate for staging environment."
  }
}

variable "min_size" {
  description = "Minimum number of instances in Auto Scaling Group"
  type        = number
  default     = 2
  
  validation {
    condition     = var.min_size >= 2 && var.min_size <= 4
    error_message = "Min size for staging environment must be between 2 and 4."
  }
}

variable "max_size" {
  description = "Maximum number of instances in Auto Scaling Group"
  type        = number
  default     = 6
  
  validation {
    condition     = var.max_size >= 4 && var.max_size <= 10
    error_message = "Max size for staging environment must be between 4 and 10."
  }
}

variable "desired_capacity" {
  description = "Desired number of instances in Auto Scaling Group"
  type        = number
  default     = 2
  
  validation {
    condition     = var.desired_capacity >= 2 && var.desired_capacity <= 6
    error_message = "Desired capacity for staging environment must be between 2 and 6."
  }
}

variable "key_pair_name" {
  description = "Name of the AWS key pair for EC2 instances"
  type        = string
  default     = ""
}

variable "enable_bastion" {
  description = "Whether to create a bastion host"
  type        = bool
  default     = true
}

#------------------------------------------------------------------------------
# Security Configuration Variables
#------------------------------------------------------------------------------
variable "allowed_ssh_cidrs" {
  description = "List of CIDR blocks allowed to SSH to bastion"
  type        = list(string)
  default     = ["10.0.0.0/8"]  # More restrictive than dev
}

variable "allowed_cidrs" {
  description = "List of CIDR blocks allowed to access the load balancer"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

#------------------------------------------------------------------------------
# Load Balancer Configuration Variables
#------------------------------------------------------------------------------
variable "enable_https" {
  description = "Enable HTTPS listener"
  type        = bool
  default     = false  # Can be enabled if certificate is available
}

variable "certificate_arn" {
  description = "ARN of SSL certificate for HTTPS"
  type        = string
  default     = ""
}

variable "enable_access_logs" {
  description = "Enable ALB access logs"
  type        = bool
  default     = false
}

variable "access_logs_bucket" {
  description = "S3 bucket for ALB access logs"
  type        = string
  default     = ""
}

variable "health_check_path" {
  description = "Health check path for load balancer"
  type        = string
  default     = "/"
}

#------------------------------------------------------------------------------
# Database Configuration Variables
#------------------------------------------------------------------------------
variable "db_engine" {
  description = "Database engine"
  type        = string
  default     = "postgres"
  
  validation {
    condition     = contains(["postgres", "mysql", "mariadb"], var.db_engine)
    error_message = "Database engine must be postgres, mysql, or mariadb."
  }
}

variable "db_engine_version" {
  description = "Database engine version"
  type        = string
  default     = "15.4"
}

variable "db_instance_class" {
  description = "Database instance class"
  type        = string
  default     = "db.t3.small"
  
  validation {
    condition = contains([
      "db.t3.micro", "db.t3.small", "db.t3.medium", "db.t3.large",
      "db.r5.large", "db.r5.xlarge"
    ], var.db_instance_class)
    error_message = "DB instance class must be appropriate for staging environment."
  }
}

variable "db_allocated_storage" {
  description = "Initial allocated storage for database in GB"
  type        = number
  default     = 50
  
  validation {
    condition     = var.db_allocated_storage >= 20 && var.db_allocated_storage <= 200
    error_message = "DB allocated storage for staging must be between 20 and 200 GB."
  }
}

variable "db_max_allocated_storage" {
  description = "Maximum allocated storage for database autoscaling in GB"
  type        = number
  default     = 100
  
  validation {
    condition     = var.db_max_allocated_storage >= 50 && var.db_max_allocated_storage <= 500
    error_message = "DB max allocated storage for staging must be between 50 and 500 GB."
  }
}

variable "database_name" {
  description = "Name of the database"
  type        = string
  default     = "stagingdb"
  
  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9_]*$", var.database_name))
    error_message = "Database name must start with a letter and contain only alphanumeric characters and underscores."
  }
}

variable "database_username" {
  description = "Username for the database"
  type        = string
  default     = "dbadmin"
  
  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9_]*$", var.database_username))
    error_message = "Database username must start with a letter and contain only alphanumeric characters and underscores."
  }
}

variable "enable_multi_az" {
  description = "Enable Multi-AZ deployment for database"
  type        = bool
  default     = false  # Single AZ for cost optimization in staging
}

#------------------------------------------------------------------------------
# Monitoring and Observability Variables
#------------------------------------------------------------------------------
variable "enable_detailed_monitoring" {
  description = "Enable detailed CloudWatch monitoring"
  type        = bool
  default     = true  # Enabled for staging testing
}

variable "enable_performance_insights" {
  description = "Enable RDS Performance Insights"
  type        = bool
  default     = true  # Enabled for staging testing
}

variable "enable_enhanced_monitoring" {
  description = "Enable RDS Enhanced Monitoring"
  type        = bool
  default     = true  # Enabled for staging testing
}

variable "enable_backup" {
  description = "Enable automated backups"
  type        = bool
  default     = true
}

variable "backup_retention_days" {
  description = "Number of days to retain backups"
  type        = number
  default     = 7
  
  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 14
    error_message = "Backup retention for staging should be between 1 and 14 days."
  }
}

variable "log_retention_days" {
  description = "CloudWatch logs retention period"
  type        = number
  default     = 7
  
  validation {
    condition     = contains([1, 3, 5, 7, 14, 30], var.log_retention_days)
    error_message = "Log retention must be 1, 3, 5, 7, 14, or 30 days."
  }
}

#------------------------------------------------------------------------------
# Notification Variables
#------------------------------------------------------------------------------
variable "enable_notifications" {
  description = "Enable SNS notifications for alerts"
  type        = bool
  default     = true
}

variable "notification_email" {
  description = "Email address for staging notifications"
  type        = string
  default     = ""
}

variable "slack_webhook_url" {
  description = "Slack webhook URL for notifications"
  type        = string
  default     = ""
  sensitive   = true
}

#------------------------------------------------------------------------------
# Dashboard and Reporting Variables
#------------------------------------------------------------------------------
variable "create_dashboard" {
  description = "Create CloudWatch dashboard"
  type        = bool
  default     = true
}

variable "enable_cost_monitoring" {
  description = "Enable cost monitoring and budgets"
  type        = bool
  default     = true
}

variable "monthly_budget_limit" {
  description = "Monthly budget limit in USD for cost alerts"
  type        = number
  default     = 200
  
  validation {
    condition     = var.monthly_budget_limit >= 50 && var.monthly_budget_limit <= 1000
    error_message = "Monthly budget limit should be between $50 and $1000 for staging."
  }
}

#------------------------------------------------------------------------------
# Testing and Quality Assurance Variables
#------------------------------------------------------------------------------
variable "enable_load_testing" {
  description = "Enable load testing configuration"
  type        = bool
  default     = false
}

variable "performance_testing_schedule" {
  description = "Cron expression for automated performance testing"
  type        = string
  default     = ""
}

variable "enable_blue_green_deployment" {
  description = "Enable blue-green deployment capability"
  type        = bool
  default     = false
}

variable "enable_canary_deployment" {
  description = "Enable canary deployment capability"
  type        = bool
  default     = false
}

#------------------------------------------------------------------------------
# Integration Variables
#------------------------------------------------------------------------------
variable "enable_ci_cd_integration" {
  description = "Enable CI/CD pipeline integration"
  type        = bool
  default     = true
}

variable "allowed_ci_cd_cidrs" {
  description = "CIDR blocks allowed for CI/CD access"
  type        = list(string)
  default     = []
}

variable "ci_cd_role_arn" {
  description = "ARN of the CI/CD role for deployments"
  type        = string
  default     = ""
}

#------------------------------------------------------------------------------
# Data Management Variables
#------------------------------------------------------------------------------
variable "enable_data_sync_from_prod" {
  description = "Enable data synchronization from production"
  type        = bool
  default     = false
}

variable "data_sync_schedule" {
  description = "Cron expression for data sync from production"
  type        = string
  default     = "0 2 * * SUN"  # Weekly on Sunday at 2 AM
}

variable "enable_anonymization" {
  description = "Enable data anonymization for staging"
  type        = bool
  default     = true
}

#------------------------------------------------------------------------------
# Compliance and Security Variables
#------------------------------------------------------------------------------
variable "enable_security_scanning" {
  description = "Enable automated security scanning"
  type        = bool
  default     = true
}

variable "enable_compliance_monitoring" {
  description = "Enable compliance monitoring"
  type        = bool
  default     = true
}

variable "require_mfa_for_access" {
  description = "Require MFA for sensitive operations"
  type        = bool
  default     = true
}

#------------------------------------------------------------------------------
# Environment Refresh Variables
#------------------------------------------------------------------------------
variable "auto_refresh_schedule" {
  description = "Cron expression for automatic environment refresh"
  type        = string
  default     = ""  # Disabled by default
}

variable "environment_ttl_hours" {
  description = "Time-to-live for staging environment in hours (0 = no TTL)"
  type        = number
  default     = 0
  
  validation {
    condition     = var.environment_ttl_hours >= 0 && var.environment_ttl_hours <= 168
    error_message = "Environment TTL must be between 0 and 168 hours (1 week)."
  }
}