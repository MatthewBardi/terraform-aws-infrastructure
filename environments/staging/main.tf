# Terraform configuration
terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.1"
    }
  }

  # Backend configuration - Update these values after running setup-backend.sh
  backend "s3" {
    bucket         = "terraform-state-YOUR_ACCOUNT_ID-us-west-2"  # Replace with your bucket name
    key            = "staging/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}

# Configure the AWS Provider
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment   = var.environment
      Project       = var.project_name
      Owner         = var.owner
      CreatedBy     = "Terraform"
      CostCenter    = "Staging"
      BackupPolicy  = "staging"
      Compliance    = "required"
    }
  }
}

# Get current AWS account ID and region
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# Local values for resource naming and tagging
locals {
  name_prefix = "${var.project_name}-${var.environment}"
  
  common_tags = {
    Environment   = var.environment
    Project       = var.project_name
    Owner         = var.owner
    CreatedBy     = "Terraform"
    Repository    = "terraform-multi-env"
    LastUpdated   = timestamp()
    Purpose       = "pre-production-testing"
  }

  # Environment-specific configurations
  vpc_cidr = "10.1.0.0/16"  # Different from dev to avoid conflicts
  
  availability_zones = data.aws_availability_zones.available.names
  
  public_subnet_cidrs  = ["10.1.1.0/24", "10.1.2.0/24", "10.1.3.0/24"]
  private_subnet_cidrs = ["10.1.11.0/24", "10.1.12.0/24", "10.1.13.0/24"]
}

# Get available AZs
data "aws_availability_zones" "available" {
  state = "available"
}

#------------------------------------------------------------------------------
# VPC Module
#------------------------------------------------------------------------------
module "vpc" {
  source = "../../modules/vpc"

  # Basic configuration
  environment    = var.environment
  project_name   = var.project_name
  
  # Network configuration
  vpc_cidr               = local.vpc_cidr
  availability_zones     = local.availability_zones
  public_subnet_cidrs    = local.public_subnet_cidrs
  private_subnet_cidrs   = local.private_subnet_cidrs
  
  # Features
  enable_nat_gateway     = true
  enable_vpn_gateway     = false
  enable_dns_hostnames   = true
  enable_dns_support     = true
  
  tags = local.common_tags
}

#------------------------------------------------------------------------------
# Compute Module
#------------------------------------------------------------------------------
module "compute" {
  source = "../../modules/compute"

  # Basic configuration
  environment    = var.environment
  project_name   = var.project_name
  
  # Network configuration
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  public_subnet_ids  = module.vpc.public_subnet_ids
  
  # Instance configuration
  instance_type    = var.instance_type
  min_size        = var.min_size
  max_size        = var.max_size
  desired_capacity = var.desired_capacity
  key_pair_name   = var.key_pair_name
  
  # Features
  enable_bastion                = var.enable_bastion
  enable_monitoring            = true
  enable_instance_refresh      = true
  health_check_type           = "ELB"
  health_check_grace_period   = 300
  
  # Security
  allowed_ssh_cidrs = var.allowed_ssh_cidrs
  create_iam_role   = true
  
  # Storage
  root_volume_size      = 30  # Larger for staging
  root_volume_type      = "gp3"
  root_volume_encrypted = true
  
  # Scaling thresholds (more sensitive than dev)
  cpu_high_threshold    = 75
  cpu_low_threshold     = 25
  scale_up_adjustment   = 2
  scale_down_adjustment = -1
  
  # Target group ARNs will be provided after load balancer is created
  target_group_arns = [module.loadbalancer.target_group_arn]
  
  additional_tags = local.common_tags
}

#------------------------------------------------------------------------------
# Load Balancer Module
#------------------------------------------------------------------------------
module "loadbalancer" {
  source = "../../modules/loadbalancer"

  # Basic configuration
  environment    = var.environment
  project_name   = var.project_name
  
  # Network configuration
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  
  # Load balancer configuration
  load_balancer_type = "application"
  ip_address_type   = "ipv4"
  
  # SSL/HTTPS configuration (can be enabled for staging)
  enable_https           = var.enable_https
  enable_http_redirect   = var.enable_https
  certificate_arn        = var.certificate_arn
  
  # Security
  allowed_cidrs = var.allowed_cidrs
  
  # Health checks (more stringent than dev)
  health_check_enabled    = true
  health_check_path      = var.health_check_path
  health_check_port      = "traffic-port"
  health_check_protocol  = "HTTP"
  health_check_interval  = 30
  health_check_timeout   = 5
  healthy_threshold      = 3
  unhealthy_threshold    = 3
  health_check_matcher   = "200"
  
  # Target group configuration
  target_type         = "instance"
  target_port         = 80
  target_protocol     = "HTTP"
  deregistration_delay = 300  # Standard for staging
  
  # Features
  enable_deletion_protection        = false  # Can be destroyed for staging
  enable_cross_zone_load_balancing = true
  idle_timeout                     = 60
  
  # Logging (enabled for staging testing)
  access_logs_enabled = var.enable_access_logs
  access_logs_bucket  = var.access_logs_bucket
  access_logs_prefix  = "staging-alb-logs"
  
  # WAF (disabled for staging)
  enable_waf = false
  
  additional_tags = local.common_tags
}

#------------------------------------------------------------------------------
# Database Module
#------------------------------------------------------------------------------
module "database" {
  source = "../../modules/database"

  # Basic configuration
  environment    = var.environment
  project_name   = var.project_name
  
  # Network configuration
  vpc_id                      = module.vpc.vpc_id
  private_subnet_ids          = module.vpc.private_subnet_ids
  allowed_security_group_ids  = [module.compute.web_security_group_id]
  allowed_cidrs              = [local.vpc_cidr]
  
  # Database configuration
  engine                 = var.db_engine
  engine_version        = var.db_engine_version
  instance_class        = var.db_instance_class
  allocated_storage     = var.db_allocated_storage
  max_allocated_storage = var.db_max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true
  
  # Database settings
  database_name     = var.database_name
  database_username = var.database_username
  
  # Password management
  manage_master_user_password = true
  create_random_password     = false
  
  # Backup and maintenance (production-like)
  backup_retention_period = var.backup_retention_days
  backup_window          = "03:00-04:00"
  maintenance_window     = "sun:04:00-sun:05:00"
  
  # High availability (single-AZ for staging cost optimization)
  multi_az = var.enable_multi_az
  
  # Security
  publicly_accessible = false
  deletion_protection = false  # Can be destroyed for staging
  
  # Monitoring (enabled for staging testing)
  monitoring_interval             = var.enable_enhanced_monitoring ? 60 : 0
  performance_insights_enabled    = var.enable_performance_insights
  enabled_cloudwatch_logs_exports = ["postgresql"]
  
  # Snapshots
  skip_final_snapshot              = false
  copy_tags_to_snapshot           = true
  final_snapshot_identifier_prefix = "staging-final-snapshot"
  
  # Features
  auto_minor_version_upgrade = true
  apply_immediately         = false  # More conservative for staging
  
  # Subnet group
  create_db_subnet_group = true
  
  # Logging
  create_cloudwatch_log_group                = true
  cloudwatch_log_group_retention_in_days     = var.log_retention_days
  
  # Monitoring role
  create_monitoring_role = var.enable_enhanced_monitoring
  
  tags = local.common_tags
}

#------------------------------------------------------------------------------
# Additional Staging-Specific Resources
#------------------------------------------------------------------------------

# SNS Topic for Staging Notifications
resource "aws_sns_topic" "staging_alerts" {
  count = var.enable_notifications ? 1 : 0
  
  name = "${local.name_prefix}-alerts"

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-alerts"
      Type = "Notifications"
    }
  )
}

resource "aws_sns_topic_subscription" "email_alerts" {
  count = var.enable_notifications && var.notification_email != "" ? 1 : 0
  
  topic_arn = aws_sns_topic.staging_alerts[0].arn
  protocol  = "email"
  endpoint  = var.notification_email
}

# CloudWatch Dashboard for Staging Environment
resource "aws_cloudwatch_dashboard" "staging_overview" {
  count = var.create_dashboard ? 1 : 0
  
  dashboard_name = "${local.name_prefix}-overview"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", module.loadbalancer.load_balancer_arn_suffix],
            [".", "TargetResponseTime", ".", "."],
            [".", "HTTPCode_Target_2XX_Count", ".", "."],
            [".", "HTTPCode_Target_4XX_Count", ".", "."],
            [".", "HTTPCode_Target_5XX_Count", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = data.aws_region.current.name
          title   = "Load Balancer Metrics"
          period  = 300
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", module.compute.autoscaling_group_name],
            ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", module.database.db_instance_id],
            [".", "DatabaseConnections", ".", "."],
            [".", "FreeStorageSpace", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = data.aws_region.current.name
          title   = "Infrastructure Metrics"
          period  = 300
        }
      }
    ]
  })
}

#------------------------------------------------------------------------------
# Outputs
#------------------------------------------------------------------------------
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

output "load_balancer_dns_name" {
  description = "DNS name of the load balancer"
  value       = module.loadbalancer.load_balancer_dns_name
}

output "load_balancer_url" {
  description = "URL of the load balancer"
  value       = module.loadbalancer.load_balancer_url
}

output "bastion_public_ip" {
  description = "Public IP of the bastion host"
  value       = module.compute.bastion_public_ip
}

output "database_endpoint" {
  description = "RDS instance endpoint"
  value       = module.database.db_instance_endpoint
  sensitive   = true
}

output "database_secret_arn" {
  description = "ARN of the database master user secret"
  value       = module.database.db_master_user_secret_arn
}

output "autoscaling_group_name" {
  description = "Name of the Auto Scaling Group"
  value       = module.compute.autoscaling_group_name
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic for alerts"
  value       = var.enable_notifications ? aws_sns_topic.staging_alerts[0].arn : null
}

output "cloudwatch_dashboard_url" {
  description = "URL of the CloudWatch dashboard"
  value = var.create_dashboard ? "https://${data.aws_region.current.name}.console.aws.amazon.com/cloudwatch/home?region=${data.aws_region.current.name}#dashboards:name=${aws_cloudwatch_dashboard.staging_overview[0].dashboard_name}" : null
}

# Summary output for easy reference
output "deployment_summary" {
  description = "Summary of deployed resources"
  value = {
    environment           = var.environment
    project              = var.project_name
    vpc_id               = module.vpc.vpc_id
    load_balancer_url    = module.loadbalancer.load_balancer_url
    bastion_ip           = module.compute.bastion_public_ip
    database_engine      = var.db_engine
    auto_scaling_group   = module.compute.autoscaling_group_name
    region               = data.aws_region.current.name
    account_id           = data.aws_caller_identity.current.account_id
    https_enabled        = var.enable_https
    monitoring_enabled   = var.enable_enhanced_monitoring
    notifications_enabled = var.enable_notifications
    dashboard_created    = var.create_dashboard
  }
}