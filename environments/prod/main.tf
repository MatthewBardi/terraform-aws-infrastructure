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
    key            = "prod/terraform.tfstate"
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
      CostCenter    = "Production"
      BackupPolicy  = "critical"
      Compliance    = "required"
      DataClass     = "confidential"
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
    Purpose       = "production-workload"
    Criticality   = "high"
  }

  # Environment-specific configurations
  vpc_cidr = "10.2.0.0/16"  # Different from dev/staging to avoid conflicts
  
  availability_zones = data.aws_availability_zones.available.names
  
  public_subnet_cidrs  = ["10.2.1.0/24", "10.2.2.0/24", "10.2.3.0/24"]
  private_subnet_cidrs = ["10.2.11.0/24", "10.2.12.0/24", "10.2.13.0/24"]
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

  environment    = var.environment
  project_name   = var.project_name
  
  vpc_cidr               = local.vpc_cidr
  availability_zones     = local.availability_zones
  public_subnet_cidrs    = local.public_subnet_cidrs
  private_subnet_cidrs   = local.private_subnet_cidrs
  
  enable_nat_gateway     = true
  enable_vpn_gateway     = var.enable_vpn_gateway
  enable_dns_hostnames   = true
  enable_dns_support     = true
  
  tags = local.common_tags
}

#------------------------------------------------------------------------------
# Compute Module
#------------------------------------------------------------------------------
module "compute" {
  source = "../../modules/compute"

  environment    = var.environment
  project_name   = var.project_name
  
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  public_subnet_ids  = module.vpc.public_subnet_ids
  
  instance_type    = var.instance_type
  min_size        = var.min_size
  max_size        = var.max_size
  desired_capacity = var.desired_capacity
  key_pair_name   = var.key_pair_name
  
  enable_bastion                = var.enable_bastion
  enable_monitoring            = true
  enable_instance_refresh      = true
  health_check_type           = "ELB"
  health_check_grace_period   = 300
  
  allowed_ssh_cidrs = var.allowed_ssh_cidrs
  create_iam_role   = true
  
  root_volume_size      = var.root_volume_size
  root_volume_type      = "gp3"
  root_volume_encrypted = true
  
  cpu_high_threshold    = var.scale_up_cpu_threshold
  cpu_low_threshold     = var.scale_down_cpu_threshold
  scale_up_adjustment   = var.scale_up_adjustment
  scale_down_adjustment = var.scale_down_adjustment
  
  target_group_arns = [module.loadbalancer.target_group_arn]
  
  additional_tags = local.common_tags
}

#------------------------------------------------------------------------------
# Load Balancer Module
#------------------------------------------------------------------------------
module "loadbalancer" {
  source = "../../modules/loadbalancer"

  environment    = var.environment
  project_name   = var.project_name
  
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  
  load_balancer_type = "application"
  ip_address_type   = "ipv4"
  
  enable_https           = var.enable_https
  enable_http_redirect   = var.enable_https
  certificate_arn        = var.certificate_arn
  
  allowed_cidrs = var.allowed_cidrs
  
  health_check_enabled    = true
  health_check_path      = var.health_check_path
  health_check_port      = "traffic-port"
  health_check_protocol  = "HTTP"
  health_check_interval  = 30
  health_check_timeout   = 5
  healthy_threshold      = 3
  unhealthy_threshold    = 2  # More aggressive for production
  health_check_matcher   = "200"
  
  target_type         = "instance"
  target_port         = 80
  target_protocol     = "HTTP"
  deregistration_delay = var.deregistration_delay
  
  enable_deletion_protection        = true  # Production protection
  enable_cross_zone_load_balancing = true
  idle_timeout                     = 300   # Longer for production
  
  access_logs_enabled = var.enable_access_logs
  access_logs_bucket  = var.access_logs_bucket
  access_logs_prefix  = "prod-alb-logs"
  
  enable_waf    = var.enable_waf
  waf_acl_arn  = var.waf_acl_arn
  
  additional_tags = local.common_tags
}

#------------------------------------------------------------------------------
# Database Module
#------------------------------------------------------------------------------
module "database" {
  source = "../../modules/database"

  environment    = var.environment
  project_name   = var.project_name
  
  vpc_id                      = module.vpc.vpc_id
  private_subnet_ids          = module.vpc.private_subnet_ids
  allowed_security_group_ids  = [module.compute.web_security_group_id]
  allowed_cidrs              = [local.vpc_cidr]
  
  engine                 = var.db_engine
  engine_version        = var.db_engine_version
  instance_class        = var.db_instance_class
  allocated_storage     = var.db_allocated_storage
  max_allocated_storage = var.db_max_allocated_storage
  storage_type          = var.db_storage_type
  iops                  = var.db_iops
  storage_throughput    = var.db_storage_throughput
  storage_encrypted     = true
  
  database_name     = var.database_name
  database_username = var.database_username
  
  manage_master_user_password = true
  create_random_password     = false
  
  backup_retention_period = var.backup_retention_days
  backup_window          = var.backup_window
  maintenance_window     = var.maintenance_window
  
  multi_az = true  # Always enabled for production
  
  publicly_accessible = false
  deletion_protection = true  # Production protection
  
  monitoring_interval             = 60  # Enhanced monitoring
  performance_insights_enabled    = true
  performance_insights_retention_period = var.performance_insights_retention_days
  enabled_cloudwatch_logs_exports = var.db_logs_exports
  
  skip_final_snapshot              = false
  copy_tags_to_snapshot           = true
  final_snapshot_identifier_prefix = "prod-final-snapshot"
  
  auto_minor_version_upgrade = false  # More conservative for production
  apply_immediately         = false
  
  create_db_subnet_group = true
  
  create_cloudwatch_log_group                = true
  cloudwatch_log_group_retention_in_days     = var.log_retention_days
  
  create_monitoring_role = true
  
  tags = local.common_tags
}

#------------------------------------------------------------------------------
# Production-Specific Resources
#------------------------------------------------------------------------------

# SNS Topics for Critical Alerts
resource "aws_sns_topic" "critical_alerts" {
  name = "${local.name_prefix}-critical-alerts"
  
  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-critical-alerts"
      Type = "CriticalNotifications"
    }
  )
}

resource "aws_sns_topic" "operational_alerts" {
  name = "${local.name_prefix}-operational-alerts"
  
  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-operational-alerts"
      Type = "OperationalNotifications"
    }
  )
}

# Email subscriptions for alerts
resource "aws_sns_topic_subscription" "critical_email" {
  count = var.critical_alert_email != "" ? 1 : 0
  
  topic_arn = aws_sns_topic.critical_alerts.arn
  protocol  = "email"
  endpoint  = var.critical_alert_email
}

resource "aws_sns_topic_subscription" "operational_email" {
  count = var.operational_alert_email != "" ? 1 : 0
  
  topic_arn = aws_sns_topic.operational_alerts.arn
  protocol  = "email"
  endpoint  = var.operational_alert_email
}

# Comprehensive CloudWatch Dashboard
resource "aws_cloudwatch_dashboard" "production_overview" {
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
            [".", "HTTPCode_Target_5XX_Count", ".", "."],
            [".", "HealthyHostCount", "TargetGroup", module.loadbalancer.target_group_arn_suffix],
            [".", "UnHealthyHostCount", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = data.aws_region.current.name
          title   = "Load Balancer Performance"
          period  = 300
          stat    = "Average"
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
            [".", "ReadLatency", ".", "."],
            [".", "WriteLatency", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = data.aws_region.current.name
          title   = "Infrastructure Performance"
          period  = 300
          stat    = "Average"
        }
      }
    ]
  })
}

# Budget for cost monitoring
resource "aws_budgets_budget" "production_monthly" {
  count = var.enable_budget_alerts ? 1 : 0
  
  name         = "${local.name_prefix}-monthly-budget"
  budget_type  = "COST"
  limit_amount = var.monthly_budget_limit
  limit_unit   = "USD"
  time_unit    = "MONTHLY"
  
  cost_filters {
    tag {
      key = "Environment"
      values = [var.environment]
    }
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                 = 80
    threshold_type            = "PERCENTAGE"
    notification_type         = "ACTUAL"
    subscriber_email_addresses = var.budget_alert_emails
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                 = 90
    threshold_type            = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = var.budget_alert_emails
  }
}

#------------------------------------------------------------------------------
# Outputs
#------------------------------------------------------------------------------
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "load_balancer_dns_name" {
  description = "DNS name of the load balancer"
  value       = module.loadbalancer.load_balancer_dns_name
}

output "load_balancer_url" {
  description = "URL of the load balancer"
  value       = module.loadbalancer.load_balancer_url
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

output "critical_alerts_topic_arn" {
  description = "ARN of the critical alerts SNS topic"
  value       = aws_sns_topic.critical_alerts.arn
}

output "operational_alerts_topic_arn" {
  description = "ARN of the operational alerts SNS topic"
  value       = aws_sns_topic.operational_alerts.arn
}

output "cloudwatch_dashboard_url" {
  description = "URL of the CloudWatch dashboard"
  value = "https://${data.aws_region.current.name}.console.aws.amazon.com/cloudwatch/home?region=${data.aws_region.current.name}#dashboards:name=${aws_cloudwatch_dashboard.production_overview.dashboard_name}"
}

output "deployment_summary" {
  description = "Summary of deployed resources"
  value = {
    environment           = var.environment
    project              = var.project_name
    vpc_id               = module.vpc.vpc_id
    load_balancer_url    = module.loadbalancer.load_balancer_url
    database_engine      = var.db_engine
    auto_scaling_group   = module.compute.autoscaling_group_name
    region               = data.aws_region.current.name
    account_id           = data.aws_caller_identity.current.account_id
    https_enabled        = var.enable_https
    multi_az_enabled     = true
    deletion_protection  = true
    waf_enabled          = var.enable_waf
    budget_monitoring    = var.enable_budget_alerts
  }
}