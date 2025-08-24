#------------------------------------------------------------------------------
# PRODUCTION Environment Configuration
#------------------------------------------------------------------------------

# General Configuration
aws_region   = "us-west-2"
environment  = "prod"
project_name = "terraform-demo"
owner        = "DevOps-Team"

#------------------------------------------------------------------------------
# Compute Configuration (Production Scale)
#------------------------------------------------------------------------------

# Instance Configuration - Production sizing
instance_type    = "t3.medium"
min_size        = 3
max_size        = 15
desired_capacity = 3

# Key Pair (REQUIRED for production - create in AWS Console first)
# key_pair_name = "terraform-demo-prod-key"

# Bastion Host (recommended for secure access)
enable_bastion = true

# Storage
root_volume_size = 50  # Larger for production workloads

#------------------------------------------------------------------------------
# Security Configuration (Highly Restrictive)
#------------------------------------------------------------------------------

# SSH Access - HIGHLY RESTRICTIVE for production
allowed_ssh_cidrs = [
  # "10.0.0.0/8",         # Internal corporate networks only
  # "192.168.1.0/24",     # VPN network
  # "203.0.113.100/32"    # Specific admin IP
]

# Load Balancer Access
allowed_cidrs = [
  "0.0.0.0/0"  # Can be restricted based on your requirements
]

#------------------------------------------------------------------------------
# Load Balancer Configuration (Production Features)
#------------------------------------------------------------------------------

# HTTPS Configuration (REQUIRED for production)
enable_https    = false  # SET TO TRUE with valid certificate
certificate_arn = ""     # ADD YOUR SSL CERTIFICATE ARN HERE

# Access Logs (RECOMMENDED for production)
enable_access_logs = false  # SET TO TRUE with valid S3 bucket
# access_logs_bucket = "your-prod-alb-logs-bucket-name"

# Health Check
health_check_path = "/health"  # Assuming you have a health endpoint

# Connection draining
deregistration_delay = 300  # 5 minutes for graceful shutdowns

#------------------------------------------------------------------------------
# Auto Scaling Configuration
#------------------------------------------------------------------------------

# Scaling Thresholds (Conservative for production)
scale_up_cpu_threshold   = 70
scale_down_cpu_threshold = 30
scale_up_adjustment     = 2   # Add 2 instances when scaling up
scale_down_adjustment   = -1  # Remove 1 instance when scaling down

#------------------------------------------------------------------------------
# Database Configuration (Production Grade)
#------------------------------------------------------------------------------

# Database Engine
db_engine         = "postgres"
db_engine_version = "15.4"

# Instance Size - Production grade
db_instance_class = "db.t3.medium"  # Minimum for production

# Storage - Production allocation
db_allocated_storage     = 100
db_max_allocated_storage = 1000
db_storage_type         = "gp3"
# db_iops                = 3000    # Uncomment for higher IOPS requirements
# db_storage_throughput  = 250     # Uncomment for gp3 throughput optimization

# Database Details
database_name     = "proddb"
database_username = "dbadmin"

#------------------------------------------------------------------------------
# Backup and Maintenance (Critical for Production)
#------------------------------------------------------------------------------

# Backup Configuration
backup_retention_days = 30
backup_window        = "03:00-04:00"    # 3-4 AM UTC
maintenance_window   = "sun:04:00-sun:05:00"  # Sunday 4-5 AM UTC

# Performance Insights
performance_insights_retention_days = 7

# Database Logs
db_logs_exports = ["postgresql", "upgrade"]

#------------------------------------------------------------------------------
# Monitoring and Logging (Full Production Monitoring)
#------------------------------------------------------------------------------

# Log Retention
log_retention_days = 30  # 30 days for production

#------------------------------------------------------------------------------
# Notifications and Alerting (Critical for Production)
#------------------------------------------------------------------------------

# Critical Alerts (CONFIGURE BEFORE DEPLOYMENT)
# critical_alert_email = "devops-critical@yourcompany.com"

# Operational Alerts
# operational_alert_email = "devops-ops@yourcompany.com"

#------------------------------------------------------------------------------
# Cost Management (Important for Production)
#------------------------------------------------------------------------------

# Budget Monitoring
enable_budget_alerts = false  # SET TO TRUE and configure emails
monthly_budget_limit = 1000   # $1000/month - adjust based on your needs

# Budget Alert Recipients
budget_alert_emails = [
  # "finance@yourcompany.com",
  # "devops-lead@yourcompany.com"
]

#------------------------------------------------------------------------------
# Advanced Production Features
#------------------------------------------------------------------------------

# WAF (Web Application Firewall) - RECOMMENDED
enable_waf = false  # SET TO TRUE with valid WAF ACL
# waf_acl_arn = "arn:aws:wafv2:us-west-2:ACCOUNT:webacl/WEBACL_NAME/WEBACL_ID"

# VPN Gateway (if needed for hybrid connectivity)
enable_vpn_gateway = false

#------------------------------------------------------------------------------
# CRITICAL PRODUCTION CHECKLIST BEFORE DEPLOYMENT:
#------------------------------------------------------------------------------

# ✅ SECURITY:
# [ ] Configure restricted SSH access (allowed_ssh_cidrs)
# [ ] Set up SSL certificate and enable HTTPS
# [ ] Review and restrict load balancer access (allowed_cidrs)
# [ ] Enable WAF if applicable
# [ ] Ensure all passwords are managed by AWS Secrets Manager

# ✅ MONITORING:
# [ ] Configure critical alert email addresses
# [ ] Set up operational alert email addresses
# [ ] Review and adjust budget limits
# [ ] Configure budget alert recipients

# ✅ BACKUP & RECOVERY:
# [ ] Verify backup retention meets compliance requirements
# [ ] Test restore procedures
# [ ] Document disaster recovery processes
# [ ] Schedule backup window during low-traffic period

# ✅ PERFORMANCE:
# [ ] Load test with expected production traffic
# [ ] Verify auto-scaling thresholds
# [ ] Monitor database performance
# [ ] Set up performance baselines

# ✅ COMPLIANCE:
# [ ] Review all security configurations
# [ ] Ensure deletion protection is enabled
# [ ] Verify encryption is enabled for all data
# [ ] Document all configurations for audits

# ✅ OPERATIONS:
# [ ] Set up monitoring dashboards
# [ ] Create runbooks for common operations
# [ ] Train team on production procedures
# [ ] Establish change management process

#------------------------------------------------------------------------------
# PRODUCTION DEPLOYMENT STEPS:
#------------------------------------------------------------------------------

# 1. PREPARATION:
#    - Update backend S3 bucket name in main.tf
#    - Create SSL certificate in AWS Certificate Manager
#    - Create S3 bucket for ALB access logs
#    - Set up WAF ACL if needed

# 2. SECURITY SETUP:
#    - Create production SSH key pair
#    - Configure allowed_ssh_cidrs with your IP ranges
#    - Review all security group configurations

# 3. NOTIFICATION SETUP:
#    - Configure email addresses for alerts
#    - Test SNS topic subscriptions
#    - Set up Slack webhooks if needed

# 4. MONITORING SETUP:
#    - Enable budget alerts with appropriate emails
#    - Configure CloudWatch alarms
#    - Set up operational dashboards

# 5. DEPLOYMENT:
#    - Deploy during maintenance window
#    - Monitor all metrics during initial deployment
#    - Perform smoke tests after deployment
#    - Document any issues and resolutions

# 6. POST-DEPLOYMENT:
#    - Verify all monitoring is working
#    - Test alert notifications
#    - Perform load testing
#    - Update documentation and runbooks

#------------------------------------------------------------------------------
# REMEMBER: This is PRODUCTION - Double-check everything before applying!
#------------------------------------------------------------------------------