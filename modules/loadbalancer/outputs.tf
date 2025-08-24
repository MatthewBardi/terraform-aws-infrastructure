#------------------------------------------------------------------------------
# Load Balancer Outputs
#------------------------------------------------------------------------------
output "load_balancer_id" {
  description = "ID of the load balancer"
  value       = aws_lb.main.id
}

output "load_balancer_arn" {
  description = "ARN of the load balancer"
  value       = aws_lb.main.arn
}

output "load_balancer_arn_suffix" {
  description = "ARN suffix of the load balancer"
  value       = aws_lb.main.arn_suffix
}

output "load_balancer_dns_name" {
  description = "DNS name of the load balancer"
  value       = aws_lb.main.dns_name
}

output "load_balancer_zone_id" {
  description = "Zone ID of the load balancer"
  value       = aws_lb.main.zone_id
}

output "load_balancer_hosted_zone_id" {
  description = "Hosted zone ID of the load balancer (for Route 53)"
  value       = aws_lb.main.zone_id
}

output "load_balancer_type" {
  description = "Type of the load balancer"
  value       = aws_lb.main.load_balancer_type
}

output "load_balancer_name" {
  description = "Name of the load balancer"
  value       = aws_lb.main.name
}

#------------------------------------------------------------------------------
# Target Group Outputs
#------------------------------------------------------------------------------
output "target_group_id" {
  description = "ID of the target group"
  value       = aws_lb_target_group.main.id
}

output "target_group_arn" {
  description = "ARN of the target group"
  value       = aws_lb_target_group.main.arn
}

output "target_group_arn_suffix" {
  description = "ARN suffix of the target group"
  value       = aws_lb_target_group.main.arn_suffix
}

output "target_group_name" {
  description = "Name of the target group"
  value       = aws_lb_target_group.main.name
}

output "target_group_port" {
  description = "Port of the target group"
  value       = aws_lb_target_group.main.port
}

output "target_group_protocol" {
  description = "Protocol of the target group"
  value       = aws_lb_target_group.main.protocol
}

#------------------------------------------------------------------------------
# Listener Outputs
#------------------------------------------------------------------------------
output "http_listener_arn" {
  description = "ARN of the HTTP listener"
  value       = aws_lb_listener.http.arn
}

output "http_listener_id" {
  description = "ID of the HTTP listener"
  value       = aws_lb_listener.http.id
}

output "https_listener_arn" {
  description = "ARN of the HTTPS listener"
  value       = var.enable_https ? aws_lb_listener.https[0].arn : null
}

output "https_listener_id" {
  description = "ID of the HTTPS listener"
  value       = var.enable_https ? aws_lb_listener.https[0].id : null
}

#------------------------------------------------------------------------------
# Security Group Outputs
#------------------------------------------------------------------------------
output "security_group_id" {
  description = "ID of the load balancer security group"
  value       = aws_security_group.alb.id
}

output "security_group_arn" {
  description = "ARN of the load balancer security group"
  value       = aws_security_group.alb.arn
}

output "security_group_name" {
  description = "Name of the load balancer security group"
  value       = aws_security_group.alb.name
}

#------------------------------------------------------------------------------
# Access Logs S3 Bucket Outputs
#------------------------------------------------------------------------------
output "access_logs_bucket_id" {
  description = "ID of the S3 bucket for access logs"
  value       = var.access_logs_enabled ? aws_s3_bucket.access_logs[0].id : null
}

output "access_logs_bucket_arn" {
  description = "ARN of the S3 bucket for access logs"
  value       = var.access_logs_enabled ? aws_s3_bucket.access_logs[0].arn : null
}

output "access_logs_bucket_domain_name" {
  description = "Domain name of the S3 bucket for access logs"
  value       = var.access_logs_enabled ? aws_s3_bucket.access_logs[0].bucket_domain_name : null
}

#------------------------------------------------------------------------------
# CloudWatch Alarm Outputs
#------------------------------------------------------------------------------
output "target_response_time_alarm_arn" {
  description = "ARN of the target response time alarm"
  value       = aws_cloudwatch_metric_alarm.target_response_time.arn
}

output "unhealthy_host_count_alarm_arn" {
  description = "ARN of the unhealthy host count alarm"
  value       = aws_cloudwatch_metric_alarm.unhealthy_host_count.arn
}

output "http_5xx_count_alarm_arn" {
  description = "ARN of the HTTP 5XX count alarm"
  value       = aws_cloudwatch_metric_alarm.http_5xx_count.arn
}

#------------------------------------------------------------------------------
# Route 53 Health Check Outputs
#------------------------------------------------------------------------------
output "route53_health_check_id" {
  description = "ID of the Route 53 health check"
  value       = var.environment == "prod" ? aws_route53_health_check.main[0].id : null
}

output "route53_health_check_arn" {
  description = "ARN of the Route 53 health check"
  value       = var.environment == "prod" ? aws_route53_health_check.main[0].arn : null
}

#------------------------------------------------------------------------------
# WAF Association Outputs
#------------------------------------------------------------------------------
output "waf_association_id" {
  description = "ID of the WAF association"
  value       = local.final_enable_waf && var.waf_acl_arn != "" ? aws_wafv2_web_acl_association.main[0].id : null
}

#------------------------------------------------------------------------------
# Load Balancer Configuration Summary
#------------------------------------------------------------------------------
output "load_balancer_configuration" {
  description = "Summary of load balancer configuration"
  value = {
    environment                      = var.environment
    load_balancer_type              = var.load_balancer_type
    scheme                          = "internet-facing"
    ip_address_type                 = var.ip_address_type
    deletion_protection_enabled     = local.final_deletion_protection
    cross_zone_load_balancing      = var.enable_cross_zone_load_balancing
    access_logs_enabled            = var.access_logs_enabled
    https_enabled                  = var.enable_https
    http_redirect_enabled          = var.enable_http_redirect
    waf_enabled                    = local.final_enable_waf
    stickiness_enabled             = var.stickiness_enabled
    health_check_enabled           = var.health_check_enabled
    route53_health_check_enabled   = var.environment == "prod"
  }
}

#------------------------------------------------------------------------------
# Health Check Configuration
#------------------------------------------------------------------------------
output "health_check_configuration" {
  description = "Summary of health check configuration"
  value = {
    enabled             = var.health_check_enabled
    path                = var.health_check_path
    port                = var.health_check_port
    protocol            = var.health_check_protocol
    interval            = var.health_check_interval
    timeout             = var.health_check_timeout
    healthy_threshold   = var.healthy_threshold
    unhealthy_threshold = var.unhealthy_threshold
    matcher             = var.health_check_matcher
  }
}

#------------------------------------------------------------------------------
# Target Group Configuration
#------------------------------------------------------------------------------
output "target_group_configuration" {
  description = "Summary of target group configuration"
  value = {
    name                 = aws_lb_target_group.main.name
    port                 = var.target_port
    protocol             = var.target_protocol
    target_type          = var.target_type
    deregistration_delay = var.deregistration_delay
    slow_start          = var.slow_start
    stickiness_enabled  = var.stickiness_enabled
    stickiness_type     = var.stickiness_type
    stickiness_duration = var.stickiness_duration
  }
}

#------------------------------------------------------------------------------
# Computed URLs
#------------------------------------------------------------------------------
output "load_balancer_url" {
  description = "URL of the load balancer"
  value       = var.enable_https ? "https://${aws_lb.main.dns_name}" : "http://${aws_lb.main.dns_name}"
}

output "load_balancer_http_url" {
  description = "HTTP URL of the load balancer"
  value       = "http://${aws_lb.main.dns_name}"
}

output "load_balancer_https_url" {
  description = "HTTPS URL of the load balancer"
  value       = var.enable_https ? "https://${aws_lb.main.dns_name}" : null
}

#------------------------------------------------------------------------------
# Environment-Specific Outputs
#------------------------------------------------------------------------------
output "environment_specific_config" {
  description = "Environment-specific configuration applied"
  value = {
    environment         = var.environment
    deletion_protection = local.final_deletion_protection
    idle_timeout       = local.final_idle_timeout
    waf_enabled        = local.final_enable_waf
  }
}