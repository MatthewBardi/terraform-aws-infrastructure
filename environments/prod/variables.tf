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
  default     = "prod"
  
  validation {
    condition     = var.environment == "prod"
    error_message = "This configuration is specifically for the production environment."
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
  default     = "t3.medium"
  
  validation {
    condition = contains([
      "t3.small", "t3.medium", "t3.large", "t3.xlarge",
      "m5.large", "m5.xlarge", "m5.2xlarge",
      "c5.large", "c5.xlarge", "c5.2xlarge"
    ], var.instance_type)
    error_message = "Instance type must be appropriate for production environment."
  }
}

variable "min_size" {
  description = "Minimum number of instances in Auto Scaling Group"
  type        = number
  default     = 3
  
  validation {
    condition     = var.min_size >= 2 && var.min_size <= 10
    error_message = "Min size for production environment must be between 2 and 10."
  }
}

variable "max_size" {
  description = "Maximum number of instances in Auto Scaling Group"
  type        = number
  default     = 15
  
  validation {
    condition     = var.max_size >= 5 && var.max_size <= 50
    error_message = "Max size for production environment must be between 5 and 50."
  }
}

variable "desired_capacity" {
  description = "Desired number of instances in Auto Scaling Group"
  type        = number
  default     = 3
  
  validation {
    condition     = var.desired_capacity >= 2 && var.desired_capacity <= 20
    error_message = "Desired capacity for production environment must be between 2 and 20."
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

variable "root_volume_size" {
  description = "Size of the root volume in GB"
  type        = number
  default     = 50
  
  validation {
    condition     = var.root_volume_size >= 30 && var.root_volume_size <= 500
    error_message = "Root volume size for production must be between 30 and 500 GB."
  }
}

#------------------------------------------------------------------------------
# Auto Scaling Configuration Variables
#------------------------------------------------------------------------------
variable "scale_up_cpu_threshold" {
  description = "CPU percentage threshold for scaling up"
  type        = number
  default     = 70
  
  validation {
    condition     = var.scale_up_cpu_threshold >= 50 && var.scale_up_cpu_threshold <= 90
    error_message = "Scale up CPU threshold must be between 50% and 90%."
  }
}

variable "scale_down_cpu_threshold" {
  description = "CPU percentage threshold for scaling down"
  type        = number
  default     = 30
  
  validation {
    condition     = var.scale_down_cpu_threshold >= 10 && var.scale_down_cpu_threshold <= 50
    error_message = "Scale down CPU threshold must be between 10% and 50%."
  }
}

variable "scale_up_adjustment" {
  description = "Number of instances to add when scaling up"
  type        = number
  default     = 2
  
  validation {
    condition     = var.scale_up_adjustment >= 1 && var.scale_up_adjustment <= 5
    error_message = "Scale up adjustment must be between 1 and 5 instances."
  }
}

variable "scale_down_adjustment" {
  description = "Number of instances to remove when scaling down (negative number)"
  type        = number
  default     = -1
  
  validation {
    condition     = var.scale_down_adjustment >= -3 && var.scale_down_adjustment <= -1
    error_message = "Scale down adjustment must be between -3 and -1 instances."
  }
}

#------------------------------------------------------------------------------
# Security Configuration Variables
#------------------------------------------------------------------------------
variable "allowed_ssh_cidrs" {
  description = "List of CIDR blocks allowed to SSH to bastion"
  type        = list(string)
  default     = []  # Empty by default - must be explicitly configured
  
  validation {
    condition     = length(var.allowed_ssh_cidrs) <= 10
    error_message = "Maximum of 10 CIDR blocks allowed for SSH access."
  }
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
  default     = false  # Should be true for production with valid certificate
}

variable "certificate_arn" {
  description = "ARN of SSL certificate for HTTPS"
  type        = string
  default     = ""
}

variable "enable_access_logs" {
  description = "Enable ALB access logs"
  type        = bool
  default     = false  # Should be true for production
}

variable "access_logs_bucket" {
  description = "S3 bucket for ALB access logs"
  type        = string
  default     = ""
}

variable "health_check_path" {
  description = "Health check path for load balancer"
  type        = string
  default     = "/health"
}

variable "deregistration_delay" {
  description = "Time for ELB to wait before changing the state of a deregistering target"
  type        = number
  default     = 300
  
  validation {
    condition     = var.deregistration_delay >= 0 && var.deregistration_delay <= 3600
    error_message = "Deregistration delay must be between 0 and 3600 seconds."
  }
}

variable "enable_waf" {
  description = "Enable Web Application Firewall"
  type        = bool
  default     = false  # Should be true for production
}

variable "waf_acl_arn" {
  description = "ARN of WAF ACL to associate with load balancer"
  type        = string
  default     = ""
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
  default     = "db.t3.medium"
  
  validation {
    condition = contains([
      "db.t3.medium", "db.t3.large", "db.t3.xlarge",
      "db.r5.large", "db.r5.xlarge", "db.r5.2xlarge",
      "db.r6g.large", "db.r6g.xlarge"
    ], var.db_instance_class)
    error_message = "DB instance class must be appropriate for production environment."
  }
}

variable "db_allocated_storage" {
  description = "Initial allocated storage for database in GB"
  type        = number
  default     = 100
  
  validation {
    condition     = var.db_allocated_storage >= 100 && var.db_allocated_storage <= 1000
    error_message = "DB allocated storage for production must be between 100 and 1000 GB."
  }
}

variable "db_max_allocated_storage" {
  description = "Maximum allocated storage for database autoscaling in GB"
  type        = number
  default     = 1000
  
  validation {
    condition     = var.db_max_allocated_storage >= 200 && var.db_max_allocated_storage <= 10000
    error_message = "DB max allocated storage for production must be between 200 and 10000 GB."
  }
}

variable "db_storage_type" {
  description = "Database storage type"
  type        = string
  default     = "gp3"
  
  validation {
    condition     = contains(["gp3", "gp2", "io1", "io2"], var.db_storage_type)
    error_message = "DB storage type must be gp3, gp2, io1, or io2."
  }
}

variable "db_iops" {
  description = "IOPS for database storage (required for io1/io2)"
  type        = number
  default     = null
}

variable "db_storage_throughput" {
  description = "Storage throughput for gp3"
  type        = number
  default     = null
}

variable "database_name" {
  description = "Name of the database"
  type        = string
  default     = "proddb"
  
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
# Backup and Maintenance Variables
#------------------------------------------------------------------------------
variable "backup_retention_days" {
  description = "Number of days to retain automated backups"
  type        = number
  default     = 30
  
  validation {
    condition     = var.backup_retention_days >= 7 && var.backup_retention_days <= 35
    error_message = "Backup retention for production should be between 7 and 35 days."
  }
}

variable "backup_window" {
  description = "Preferred backup window"
  type        = string
  default     = "03:00-04:00"
}

variable "maintenance_window" {
  description = "Preferred maintenance window"
  type        = string
  default     = "sun:04:00-sun:05:00"
}

variable "performance_insights_retention_days" {
  description = "Performance Insights retention period in days"
  type        = number
  default     = 7
  
  validation {
    condition     = contains([7, 731], var.performance_insights_retention_days)
    error_message = "Performance Insights retention must be 7 days (free) or 731 days (paid)."
  }
}

variable "db_logs_exports" {
  description = "List of database log types to export to CloudWatch"
  type        = list(string)
  default     = ["postgresql", "upgrade"]
}

#------------------------------------------------------------------------------
# Monitoring and Logging Variables
#------------------------------------------------------------------------------
variable "log_retention_days" {
  description = "CloudWatch logs retention period in days"
  type        = number
  default     = 30
  
  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1827, 3653], var.log_retention_days)
    error_message = "Log retention must be a valid CloudWatch retention period."
  }
}

#------------------------------------------------------------------------------
# Notification Variables
#------------------------------------------------------------------------------
variable "critical_alert_email" {
  description = "Email address for critical alerts"
  type        = string
  default     = ""
}

variable "operational_alert_email" {
  description = "Email address for operational alerts"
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
# Cost Management Variables
#------------------------------------------------------------------------------
variable "enable_budget_alerts" {
  description = "Enable AWS budget alerts"
  type        = bool
  default     = false  # Should be enabled for production
}

variable "monthly_budget_limit" {
  description = "Monthly budget limit in USD"
  type        = number
  default     = 1000
  
  validation {
    condition     = var.monthly_budget_limit >= 100 && var.monthly_budget_limit <= 10000
    error_message = "Monthly budget limit should be between $100 and $10,000."
  }
}

variable "budget_alert_emails" {
  description = "List of email addresses for budget alerts"
  type        = list(string)
  default     = []
}

#------------------------------------------------------------------------------
# Network Configuration Variables
#------------------------------------------------------------------------------
variable "enable_vpn_gateway" {
  description = "Enable VPN gateway for hybrid connectivity"
  type        = bool
  default     = false
}

#------------------------------------------------------------------------------
# High Availability Variables
#------------------------------------------------------------------------------
variable "enable_cross_region_backup" {
  description = "Enable cross-region backup replication"
  type        = bool
  default     = false
}

variable "backup_replica_region" {
  description = "AWS region for backup replication"
  type        = string
  default     = "us-east-1"
}

#------------------------------------------------------------------------------
# Compliance Variables
#------------------------------------------------------------------------------
variable "enable_encryption_in_transit" {
  description = "Enable encryption in transit for all services"
  type        = bool
  default     = true
}

variable "enable_detailed_logging" {
  description = "Enable detailed logging for compliance"
  type        = bool
  default     = true
}

variable "compliance_framework" {
  description = "Compliance framework requirements"
  type        = string
  default     = "none"
  
  validation {
    condition     = contains(["none", "pci", "hipaa", "sox", "gdpr"], var.compliance_framework)
    error_message = "Compliance framework must be one of: none, pci, hipaa, sox, gdpr."
  }
}

#------------------------------------------------------------------------------
# Disaster Recovery Variables
#------------------------------------------------------------------------------
variable "enable_disaster_recovery" {
  description = "Enable disaster recovery configuration"
  type        = bool
  default     = false
}

variable "dr_region" {
  description = "Disaster recovery region"
  type        = string
  default     = "us-east-1"
}

variable "rto_minutes" {
  description = "Recovery Time Objective in minutes"
  type        = number
  default     = 240  # 4 hours
  
  validation {
    condition     = var.rto_minutes >= 60 && var.rto_minutes <= 1440
    error_message = "RTO must be between 60 minutes (1 hour) and 1440 minutes (24 hours)."
  }
}

variable "rpo_minutes" {
  description = "Recovery Point Objective in minutes"
  type        = number
  default     = 60  # 1 hour
  
  validation {
    condition     = var.rpo_minutes >= 15 && var.rpo_minutes <= 720
    error_message = "RPO must be between 15 minutes and 720 minutes (12 hours)."
  }
}