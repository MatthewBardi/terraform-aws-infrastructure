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
  default     = "dev"
  
  validation {
    condition     = var.environment == "dev"
    error_message = "This configuration is specifically for the dev environment."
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
  default     = "t3.micro"
  
  validation {
    condition = contains([
      "t3.micro", "t3.small", "t3.medium", "t3.large",
      "t2.micro", "t2.small", "t2.medium"
    ], var.instance_type)
    error_message = "Instance type must be a valid t2 or t3 instance type."
  }
}

variable "min_size" {
  description = "Minimum number of instances in Auto Scaling Group"
  type        = number
  default     = 1
  
  validation {
    condition     = var.min_size >= 1 && var.min_size <= 3
    error_message = "Min size for dev environment must be between 1 and 3."
  }
}

variable "max_size" {
  description = "Maximum number of instances in Auto Scaling Group"
  type        = number
  default     = 3
  
  validation {
    condition     = var.max_size >= 1 && var.max_size <= 5
    error_message = "Max size for dev environment must be between 1 and 5."
  }
}

variable "desired_capacity" {
  description = "Desired number of instances in Auto Scaling Group"
  type        = number
  default     = 1
  
  validation {
    condition     = var.desired_capacity >= 1 && var.desired_capacity <= 3
    error_message = "Desired capacity for dev environment must be between 1 and 3."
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
  default     = ["0.0.0.0/0"]  # Restrict this to your IP in production
}

variable "allowed_cidrs" {
  description = "List of CIDR blocks allowed to access the load balancer"
  type        = list(string)
  default     = ["0.0.0.0/0"]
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
  default     = "db.t3.micro"
  
  validation {
    condition = contains([
      "db.t3.micro", "db.t3.small", "db.t3.medium",
      "db.t2.micro", "db.t2.small"
    ], var.db_instance_class)
    error_message = "DB instance class must be appropriate for dev environment."
  }
}

variable "db_allocated_storage" {
  description = "Initial allocated storage for database in GB"
  type        = number
  default     = 20
  
  validation {
    condition     = var.db_allocated_storage >= 20 && var.db_allocated_storage <= 100
    error_message = "DB allocated storage for dev must be between 20 and 100 GB."
  }
}

variable "db_max_allocated_storage" {
  description = "Maximum allocated storage for database autoscaling in GB"
  type        = number
  default     = 50
  
  validation {
    condition     = var.db_max_allocated_storage >= 20 && var.db_max_allocated_storage <= 100
    error_message = "DB max allocated storage for dev must be between 20 and 100 GB."
  }
}

variable "database_name" {
  description = "Name of the database"
  type        = string
  default     = "devdb"
  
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

#------------------------------------------------------------------------------
# Feature Flags for Development Environment
#------------------------------------------------------------------------------
variable "enable_detailed_monitoring" {
  description = "Enable detailed CloudWatch monitoring"
  type        = bool
  default     = false  # Disabled to save costs in dev
}

variable "enable_performance_insights" {
  description = "Enable RDS Performance Insights"
  type        = bool
  default     = false  # Disabled to save costs in dev
}

variable "enable_enhanced_monitoring" {
  description = "Enable RDS Enhanced Monitoring"
  type        = bool
  default     = false  # Disabled to save costs in dev
}

variable "enable_backup" {
  description = "Enable automated backups"
  type        = bool
  default     = true  # Keep minimal backups even in dev
}

variable "backup_retention_days" {
  description = "Number of days to retain backups"
  type        = number
  default     = 3
  
  validation {
    condition     = var.backup_retention_days >= 0 && var.backup_retention_days <= 7
    error_message = "Backup retention for dev should be between 0 and 7 days."
  }
}

#------------------------------------------------------------------------------
# Cost Optimization Variables
#------------------------------------------------------------------------------
variable "enable_nat_gateway" {
  description = "Enable NAT Gateway (disable to save costs, but limits internet access for private subnets)"
  type        = bool
  default     = true
}

variable "enable_flow_logs" {
  description = "Enable VPC Flow Logs"
  type        = bool
  default     = true  # Keep for security monitoring
}

variable "flow_logs_retention_days" {
  description = "CloudWatch logs retention for VPC Flow Logs"
  type        = number
  default     = 3  # Short retention to save costs
  
  validation {
    condition     = contains([1, 3, 5, 7, 14, 30], var.flow_logs_retention_days)
    error_message = "Flow logs retention must be 1, 3, 5, 7, 14, or 30 days."
  }
}

#------------------------------------------------------------------------------
# Development-Specific Variables
#------------------------------------------------------------------------------
variable "auto_shutdown_schedule" {
  description = "Cron expression for auto-shutdown (empty to disable)"
  type        = string
  default     = "0 20 * * MON-FRI"  # Shutdown at 8 PM on weekdays
}

variable "auto_startup_schedule" {
  description = "Cron expression for auto-startup (empty to disable)"
  type        = string
  default     = "0 8 * * MON-FRI"   # Start at 8 AM on weekdays
}

variable "developer_access_hours" {
  description = "Hours when developers typically need access (for cost optimization)"
  type = object({
    start_hour = number
    end_hour   = number
    timezone   = string
  })
  default = {
    start_hour = 8   # 8 AM
    end_hour   = 20  # 8 PM
    timezone   = "UTC"
  }
}

#------------------------------------------------------------------------------
# Debugging and Development Variables
#------------------------------------------------------------------------------
variable "enable_debug_logging" {
  description = "Enable debug logging for applications"
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "CloudWatch logs retention period"
  type        = number
  default     = 3
  
  validation {
    condition     = contains([1, 3, 5, 7, 14, 30], var.log_retention_days)
    error_message = "Log retention must be 1, 3, 5, 7, 14, or 30 days."
  }
}

variable "enable_ssh_access" {
  description = "Enable SSH access to instances (should be false in production)"
  type        = bool
  default     = true
}

variable "development_tools" {
  description = "List of development tools to install on instances"
  type        = list(string)
  default = [
    "git",
    "docker",
    "docker-compose",
    "htop",
    "vim",
    "curl",
    "wget"
  ]
}

#------------------------------------------------------------------------------
# Notification Variables
#------------------------------------------------------------------------------
variable "notification_email" {
  description = "Email address for development notifications"
  type        = string
  default     = ""
}

variable "slack_webhook_url" {
  description = "Slack webhook URL for notifications"
  type        = string
  default     = ""
  sensitive   = true
}