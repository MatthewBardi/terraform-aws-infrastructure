#------------------------------------------------------------------------------
# Development Environment Configuration
#------------------------------------------------------------------------------

# General Configuration
aws_region   = "us-west-2"
environment  = "dev"
project_name = "terraform-demo"
owner        = "DevOps-Team"

#------------------------------------------------------------------------------
# Compute Configuration (Optimized for Development)
#------------------------------------------------------------------------------

# Instance Configuration - Small and cost-effective
instance_type    = "t3.micro"
min_size        = 1
max_size        = 3
desired_capacity = 1

# Key Pair (Optional - Create this key pair in AWS Console first)
# Uncomment and set if you want SSH access
# key_pair_name = "terraform-demo-dev-key"

# Bastion Host
enable_bastion = true

#------------------------------------------------------------------------------
# Security Configuration
#------------------------------------------------------------------------------

# SSH Access - RESTRICT THESE IN PRODUCTION!
# Replace with your actual IP addresses for better security
allowed_ssh_cidrs = [
  "0.0.0.0/0"  # CHANGE THIS: Add your IP address, e.g., "203.0.113.1/32"
]

# Load Balancer Access - Open for development testing
allowed_cidrs = [
  "0.0.0.0/0"
]

#------------------------------------------------------------------------------
# Database Configuration (Development Settings)
#------------------------------------------------------------------------------

# Database Engine
db_engine         = "postgres"
db_engine_version = "15.4"

# Instance Size - Small for development
db_instance_class = "db.t3.micro"

# Storage - Minimal for cost savings
db_allocated_storage     = 20
db_max_allocated_storage = 50

# Database Details
database_name     = "devdb"
database_username = "dbadmin"

#------------------------------------------------------------------------------
# Cost Optimization Settings
#------------------------------------------------------------------------------

# Monitoring - Disabled to save costs
enable_detailed_monitoring    = false
enable_performance_insights  = false
enable_enhanced_monitoring   = false

# Backups - Minimal retention
enable_backup         = true
backup_retention_days = 3

# Networking - Keep NAT Gateway for functionality
enable_nat_gateway = true

# Logging - Short retention to save costs
enable_flow_logs         = true
flow_logs_retention_days = 3
log_retention_days      = 3

#------------------------------------------------------------------------------
# Development-Specific Settings
#------------------------------------------------------------------------------

# Auto Shutdown/Startup (Uncomment to enable cost savings)
# auto_shutdown_schedule = "0 20 * * MON-FRI"  # 8 PM weekdays
# auto_startup_schedule  = "0 8 * * MON-FRI"   # 8 AM weekdays

# Development Tools
enable_debug_logging = true
enable_ssh_access   = true

development_tools = [
  "git",
  "docker",
  "docker-compose",
  "htop",
  "vim",
  "curl",
  "wget",
  "jq"
]

# Working Hours (for cost optimization features)
developer_access_hours = {
  start_hour = 8    # 8 AM
  end_hour   = 20   # 8 PM
  timezone   = "UTC"
}

#------------------------------------------------------------------------------
# Notifications (Optional)
#------------------------------------------------------------------------------

# Uncomment and configure if you want notifications
# notification_email = "devops@yourcompany.com"
# slack_webhook_url = "https://hooks.slack.com/services/YOUR/SLACK/WEBHOOK"

#------------------------------------------------------------------------------
# IMPORTANT NOTES FOR DEVELOPMENT ENVIRONMENT:
#------------------------------------------------------------------------------

# 1. SECURITY REMINDERS:
#    - Change allowed_ssh_cidrs to your specific IP addresses
#    - Consider using AWS Systems Manager Session Manager instead of SSH
#    - Never commit sensitive values like passwords to version control

# 2. COST OPTIMIZATION:
#    - This configuration is optimized for low costs
#    - Consider enabling auto-shutdown for further savings
#    - Monitor your AWS billing dashboard regularly

# 3. BEFORE FIRST DEPLOYMENT:
#    - Run the backend setup script: ./scripts/setup-backend.sh
#    - Update the S3 bucket name in main.tf backend configuration
#    - Create an SSH key pair if you want EC2 access

# 4. RESOURCE LIMITS:
#    - Max 3 EC2 instances to prevent cost overruns
#    - Small database instance (db.t3.micro)
#    - Short log retention periods
#    - No expensive monitoring features enabled

# 5. DEVELOPMENT FEATURES:
#    - Debug logging enabled
#    - SSH access enabled via bastion host
#    - Development tools pre-installed on instances
#    - Relaxed security for easier testing