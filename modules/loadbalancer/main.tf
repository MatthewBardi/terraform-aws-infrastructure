# Get current AWS region and account ID
data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

# Get ELB service account for access logs
data "aws_elb_service_account" "main" {}

# Local values for consistent naming and tagging
locals {
  name_prefix = "${var.project_name}-${var.environment}"
  
  common_tags = merge(
    var.additional_tags,
    {
      Environment = var.environment
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Module      = "loadbalancer"
    }
  )

  # Environment-specific configurations
  environment_config = {
    dev = {
      enable_deletion_protection = false
      idle_timeout              = 60
      enable_waf               = false
    }
    staging = {
      enable_deletion_protection = false
      idle_timeout              = 60
      enable_waf               = false
    }
    prod = {
      enable_deletion_protection = true
      idle_timeout              = 300
      enable_waf               = true
    }
  }
  
  # Use environment-specific values or fallback to variables
  final_deletion_protection = lookup(local.environment_config[var.environment], "enable_deletion_protection", var.enable_deletion_protection)
  final_idle_timeout       = lookup(local.environment_config[var.environment], "idle_timeout", var.idle_timeout)
  final_enable_waf        = lookup(local.environment_config[var.environment], "enable_waf", var.enable_waf)
}

#------------------------------------------------------------------------------
# Security Group for Load Balancer
#------------------------------------------------------------------------------
resource "aws_security_group" "alb" {
  name_prefix = "${local.name_prefix}-alb-sg"
  vpc_id      = var.vpc_id

  # HTTP access
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidrs
    description = "HTTP access from allowed CIDRs"
  }

  # HTTPS access (if enabled)
  dynamic "ingress" {
    for_each = var.enable_https ? [1] : []
    content {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = var.allowed_cidrs
      description = "HTTPS access from allowed CIDRs"
    }
  }

  # Outbound traffic to targets
  egress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]  # Only to VPC
    description = "HTTP to targets"
  }

  egress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]  # Only to VPC
    description = "HTTPS to targets"
  }

  # Health check traffic
  egress {
    from_port   = var.target_port
    to_port     = var.target_port
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]
    description = "Health check traffic to targets"
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-alb-sg"
      Type = "LoadBalancer"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

#------------------------------------------------------------------------------
# S3 Bucket for Access Logs (if enabled)
#------------------------------------------------------------------------------
resource "aws_s3_bucket" "access_logs" {
  count = var.access_logs_enabled ? 1 : 0

  bucket = "${local.name_prefix}-alb-access-logs-${random_string.bucket_suffix[0].result}"

  tags = merge(
    local.common_tags,
    {
      Name    = "${local.name_prefix}-alb-access-logs"
      Purpose = "LoadBalancerAccessLogs"
    }
  )
}

resource "random_string" "bucket_suffix" {
  count = var.access_logs_enabled ? 1 : 0

  length  = 8
  special = false
  upper   = false
}

resource "aws_s3_bucket_versioning" "access_logs" {
  count = var.access_logs_enabled ? 1 : 0

  bucket = aws_s3_bucket.access_logs[0].id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_encryption" "access_logs" {
  count = var.access_logs_enabled ? 1 : 0

  bucket = aws_s3_bucket.access_logs[0].id

  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        sse_algorithm = "AES256"
      }
    }
  }
}

resource "aws_s3_bucket_public_access_block" "access_logs" {
  count = var.access_logs_enabled ? 1 : 0

  bucket = aws_s3_bucket.access_logs[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_policy" "access_logs" {
  count = var.access_logs_enabled ? 1 : 0

  bucket = aws_s3_bucket.access_logs[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = data.aws_elb_service_account.main.arn
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.access_logs[0].arn}/*"
      },
      {
        Effect = "Allow"
        Principal = {
          Service = "delivery.logs.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.access_logs[0].arn}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      },
      {
        Effect = "Allow"
        Principal = {
          Service = "delivery.logs.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.access_logs[0].arn
      }
    ]
  })
}

#------------------------------------------------------------------------------
# Application Load Balancer
#------------------------------------------------------------------------------
resource "aws_lb" "main" {
  name               = "${local.name_prefix}-alb"
  internal           = false
  load_balancer_type = var.load_balancer_type
  security_groups    = [aws_security_group.alb.id]
  subnets           = var.public_subnet_ids

  enable_deletion_protection       = local.final_deletion_protection
  enable_cross_zone_load_balancing = var.enable_cross_zone_load_balancing
  ip_address_type                 = var.ip_address_type

  # Access logs configuration
  dynamic "access_logs" {
    for_each = var.access_logs_enabled ? [1] : []
    content {
      bucket  = aws_s3_bucket.access_logs[0].bucket
      prefix  = var.access_logs_prefix
      enabled = true
    }
  }

  # ALB-specific settings
  dynamic "timeouts" {
    for_each = var.load_balancer_type == "application" ? [1] : []
    content {
      idle_timeout = local.final_idle_timeout
    }
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-alb"
      Type = "ApplicationLoadBalancer"
    }
  )

  depends_on = [aws_s3_bucket_policy.access_logs]
}

#------------------------------------------------------------------------------
# Target Group
#------------------------------------------------------------------------------
resource "aws_lb_target_group" "main" {
  name     = "${local.name_prefix}-tg"
  port     = var.target_port
  protocol = var.target_protocol
  vpc_id   = var.vpc_id
  target_type = var.target_type

  # Health check configuration
  health_check {
    enabled             = var.health_check_enabled
    healthy_threshold   = var.healthy_threshold
    unhealthy_threshold = var.unhealthy_threshold
    timeout             = var.health_check_timeout
    interval            = var.health_check_interval
    path                = var.health_check_path
    matcher             = var.health_check_matcher
    port                = var.health_check_port
    protocol            = var.health_check_protocol
  }

  # Stickiness configuration
  dynamic "stickiness" {
    for_each = var.stickiness_enabled ? [1] : []
    content {
      type            = var.stickiness_type
      cookie_duration = var.stickiness_duration
      enabled         = true
    }
  }

  # Advanced settings
  deregistration_delay = var.deregistration_delay
  slow_start          = var.slow_start

  # Connection draining
  lifecycle {
    create_before_destroy = true
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-tg"
      Type = "TargetGroup"
    }
  )
}

#------------------------------------------------------------------------------
# HTTP Listener
#------------------------------------------------------------------------------
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = "80"
  protocol          = "HTTP"

  # Default action - either forward or redirect to HTTPS
  dynamic "default_action" {
    for_each = var.enable_http_redirect && var.enable_https ? [1] : []
    content {
      type = "redirect"
      redirect {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
  }

  dynamic "default_action" {
    for_each = !(var.enable_http_redirect && var.enable_https) ? [1] : []
    content {
      type             = "forward"
      target_group_arn = aws_lb_target_group.main.arn
    }
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-http-listener"
      Type = "HTTPListener"
    }
  )
}

#------------------------------------------------------------------------------
# HTTPS Listener (if enabled)
#------------------------------------------------------------------------------
resource "aws_lb_listener" "https" {
  count = var.enable_https ? 1 : 0

  load_balancer_arn = aws_lb.main.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS-1-2-2017-01"
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.main.arn
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-https-listener"
      Type = "HTTPSListener"
    }
  )
}

#------------------------------------------------------------------------------
# WAF Association (if enabled)
#------------------------------------------------------------------------------
resource "aws_wafv2_web_acl_association" "main" {
  count = local.final_enable_waf && var.waf_acl_arn != "" ? 1 : 0

  resource_arn = aws_lb.main.arn
  web_acl_arn  = var.waf_acl_arn
}

#------------------------------------------------------------------------------
# CloudWatch Alarms for Load Balancer Monitoring
#------------------------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "target_response_time" {
  alarm_name          = "${local.name_prefix}-alb-target-response-time"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "TargetResponseTime"
  namespace           = "AWS/ApplicationELB"
  period              = "300"
  statistic           = "Average"
  threshold           = "0.5"
  alarm_description   = "This metric monitors ALB target response time"
  alarm_actions       = []

  dimensions = {
    LoadBalancer = aws_lb.main.arn_suffix
  }

  tags = local.common_tags
}

resource "aws_cloudwatch_metric_alarm" "unhealthy_host_count" {
  alarm_name          = "${local.name_prefix}-alb-unhealthy-hosts"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = "300"
  statistic           = "Average"
  threshold           = "0"
  alarm_description   = "This metric monitors unhealthy hosts behind ALB"
  alarm_actions       = []

  dimensions = {
    TargetGroup  = aws_lb_target_group.main.arn_suffix
    LoadBalancer = aws_lb.main.arn_suffix
  }

  tags = local.common_tags
}

resource "aws_cloudwatch_metric_alarm" "http_5xx_count" {
  alarm_name          = "${local.name_prefix}-alb-5xx-errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "HTTPCode_ELB_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = "300"
  statistic           = "Sum"
  threshold           = "10"
  alarm_description   = "This metric monitors 5XX errors from ALB"
  alarm_actions       = []
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = aws_lb.main.arn_suffix
  }

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# Route 53 Health Check (for production environments)
#------------------------------------------------------------------------------
resource "aws_route53_health_check" "main" {
  count = var.environment == "prod" ? 1 : 0

  fqdn                            = aws_lb.main.dns_name
  port                            = var.enable_https ? 443 : 80
  type                            = var.enable_https ? "HTTPS" : "HTTP"
  resource_path                   = var.health_check_path
  failure_threshold               = "3"
  request_interval                = "30"
  cloudwatch_alarm_region         = data.aws_region.current.name
  cloudwatch_alarm_name           = aws_cloudwatch_metric_alarm.unhealthy_host_count.alarm_name
  insufficient_data_health_status = "Failure"

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-health-check"
      Type = "Route53HealthCheck"
    }
  )
}