#------------------------------------------------------------------------------
# Staging Environment Configuration
#------------------------------------------------------------------------------

# General Configuration
aws_region   = "us-west-2"
environment  = "staging"
project_name = "terraform-demo"
owner        = "DevOps-Team"

#------------------------------------------------------------------------------
# Compute Configuration (Production-like sizing)
#------------------------------------------------------------------------------

# Instance Configuration - Moderate sizing for staging
instance_type    = "t3.small"
min_size        = 2
max_size        = 6
desired_capacity = 2

# Key Pair (Create this key pair in AWS Console first)
# Uncomment and set if you want SSH access
# key_pair_name = "terraform-demo-staging-key"

# Bastion Host
enable_bastion = true

#------------------------------------------------------------------------------
# Security Configuration (More restrictive than dev)
#------------------------------------------------------------------------------

# SSH Access - More restrictive than dev
# Replace with your organization's IP ranges
allowed_ssh_cidrs = [
  "10.0.0.0/8",      # Internal networks only
  # "203.0.113.0/24"  # Add your office IP range
]

# Load Balancer Access
allowed_cidrs = [
  "0.0.0.0/0"  # Can be restricted based on your needs
]

#------------------------------------------------------------------------------
# Load Balancer Configuration
#------------------------------------------------------------------------------

# HTTPS Configuration
enable_https    = false  # Set to true if you have a certificate
certificate_arn = ""     # Add your certificate ARN here if enabling HTTPS

# Access Logs (can be enabled for staging analysis)
enable_access_logs = false
# access_logs_bucket = "your-staging-alb-logs-bucket"

# Health Check
health_check_path = "/"

#------------------------------------------------------------------------------
# Database Configuration (Production-like)
#------------------------------------------------------------------------------

# Database Engine
db_engine         = "postgres"
db_engine_version = "15.4"

# Instance Size - Moderate for staging
db_instance_class = "db.t3.small"

# Storage - Moderate allocation
db_allocated_storage     = 50
db_max_allocated_storage = 100

# Database Details
database_name     = "stagingdb"
database_username = "dbadmin"

# High Availability - Single AZ for cost optimization
enable_multi_az = false

#------------------------------------------------------------------------------
# Monitoring and Observability (Enabled for testing)
#------------------------------------------------------------------------------

# Detailed Monitoring
enable_detailed_monitoring   = true
enable_performance_insights = true
enable_enhanced_monitoring  = true

# Backups
enable_backup         = true
backup_retention_days = 7

# Logging
log_retention_days = 7

#------------------------------------------------------------------------------
# Notifications and Alerting
#------------------------------------------------------------------------------

# Enable notifications for staging
enable_notifications = true

# Email notifications (uncomment and configure)
# notification_email = "staging-alerts@yourcompany.com"

# Slack notifications (uncomment and configure)
# slack_webhook_url = "https://hooks.slack.com/services/YOUR/SLACK/WEBHOOK"

#------------------------------------------------------------------------------
# Dashboard and Monitoring
#------------------------------------------------------------------------------

# CloudWatch Dashboard
create_dashboard = true

# Cost Monitoring
enable_cost_monitoring = true
monthly_budget_limit  = 200  # $200/month budget alert

#------------------------------------------------------------------------------
# Testing and Quality Assurance
#------------------------------------------------------------------------------

# Load Testing (can be enabled for performance testing)
enable_load_testing = false

# Performance Testing Schedule (weekly performance tests)
# performance_testing_schedule = "0 2 * * SUN"

# Deployment Strategies (for advanced scenarios)
enable_blue_green_deployment = false
enable_canary_deployment    = false

#------------------------------------------------------------------------------
# CI/CD Integration
#------------------------------------------------------------------------------

# CI/CD Integration
enable_ci_cd_integration = true

# CI/CD Access (add your CI/CD system IPs)
allowed_ci_cd_cidrs = [
  # "10.100.0.0/16"  # Your CI/CD network
]

# CI/CD Role (set if you have a specific deployment role)
# ci_cd_role_arn = "arn:aws:iam::YOUR_ACCOUNT:role/StagingDeploymentRole"

#------------------------------------------------------------------------------
# Data Management
#------------------------------------------------------------------------------

# Data Sync from Production (usually disabled for security)
enable_data_sync_from_prod = false

# Data sync schedule (if enabled)
# data_sync_schedule = "0 2 * * SUN"

# Data Anonymization (recommended for staging)
enable_anonymization = true

#------------------------------------------------------------------------------
# Security and Compliance
#------------------------------------------------------------------------------

# Security Scanning
enable_security_scanning    = true
enable_compliance_monitoring = true

# MFA Requirements
require_mfa_for_access = true

#------------------------------------------------------------------------------
# Environment Management
#------------------------------------------------------------------------------

# Auto Refresh (uncomment to enable periodic environment refresh)
# auto_refresh_schedule = "0 6 * * SAT"  # Every Saturday at 6 AM

# Environment TTL (uncomment to set automatic cleanup)
# environment_ttl_hours = 168  # 1 week TTL

#------------------------------------------------------------------------------
# IMPORTANT NOTES FOR STAGING ENVIRONMENT:
#------------------------------------------------------------------------------

# 1. SECURITY CONSIDERATIONS:
#    - More restrictive than dev but less than prod
#    - SSH access limited to internal networks
#    - MFA requirements enabled
#    - Security scanning enabled

# 2. MONITORING AND TESTING:
#    - Full monitoring stack enabled
#    - Performance insights for database tuning
#    - CloudWatch dashboard for visibility
#    - Cost monitoring with budget alerts

# 3. DATA MANAGEMENT:
#    - Data anonymization enabled for privacy
#    - Backup retention set to 1 week
#    - No production data sync by default

# 4. CI/CD INTEGRATION:
#    - Ready for automated deployments
#    - Configure allowed_ci_cd_cidrs for your CI/CD system
#    - Set ci_cd_role_arn if using specific deployment roles

# 5. COST OPTIMIZATION:
#    - Single-AZ database to save costs
#    - Moderate instance sizes
#    - Budget monitoring enabled
#    - Optional auto-refresh to reset environment

# 6. BEFORE DEPLOYMENT:
#    - Update backend S3 bucket name in main.tf
#    - Configure notification endpoints
#    - Set up SSL certificate if enabling HTTPS
#    - Configure CI/CD access if needed

# 7. PRODUCTION