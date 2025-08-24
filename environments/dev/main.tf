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
    key            = "dev/terraform.tfstate"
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
      CostCenter    = "Development"
      BackupPolicy  = "dev"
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
  }

  # Environment-specific configurations
  vpc_cidr = "10.0.0.0/16"
  
  availability_zones = data.aws_availability_zones.available.names
  
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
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
  root_volume_size      = 20
  root_volume_type      = "gp3"
  root_volume_encrypted = true
  
  # Scaling thresholds
  cpu_high_threshold    = 70
  cpu_low_threshold     = 30
  scale_up_adjustment   = 1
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
  
  # SSL/HTTPS configuration (disabled for dev)
  enable_https           = false
  enable_http_redirect   = false
  certificate_arn        = ""
  
  # Security
  allowed_cidrs = var.allowed_cidrs
  
  # Health checks
  health_check_enabled    = true
  health_check_path      = "/"
  health_check_port      = "traffic-port"
  health_check_protocol  = "HTTP"
  health_check_interval  = 30
  health_check_timeout   = 5
  healthy_threshold      = 2
  unhealthy_threshold    = 5
  health_check_matcher   = "200"
  
  # Target group configuration
  target_type         = "instance"
  target_port         = 80
  target_protocol     = "HTTP"
  deregistration_delay = 30  # Faster for dev
  
  # Features (disabled for dev environment)
  enable_deletion_protection        = false
  enable_cross_zone_load_balancing = true
  idle_timeout                     = 60
  
  # Logging (disabled for dev to save costs)
  access_logs_enabled = false
  
  # WAF (disabled for dev)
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
  
  # Backup and maintenance (relaxed for dev)
  backup_retention_period = 3
  backup_window          = "03:00-04:00"
  maintenance_window     = "sun:04:00-sun:05:00"
  
  # High availability (disabled for dev)
  multi_az = false
  
  # Security
  publicly_accessible = false
  deletion_protection = false
  
  # Monitoring (basic for dev)
  monitoring_interval             = 0  # Disabled for cost savings
  performance_insights_enabled    = false
  enabled_cloudwatch_logs_exports = ["postgresql"]
  
  # Snapshots
  skip_final_snapshot              = true
  copy_tags_to_snapshot           = true
  final_snapshot_identifier_prefix = "dev-final-snapshot"
  
  # Features
  auto_minor_version_upgrade = true
  apply_immediately         = true
  
  # Subnet group
  create_db_subnet_group = true
  
  # Logging
  create_cloudwatch_log_group                = true
  cloudwatch_log_group_retention_in_days     = 3
  
  # Monitoring role
  create_monitoring_role = false  # Not needed when monitoring_interval = 0
  
  tags = local.common_tags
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
  }
}