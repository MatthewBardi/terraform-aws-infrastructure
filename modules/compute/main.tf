# Get current AWS region and account ID
data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

# Get latest Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Local values for consistent naming and tagging
locals {
  name_prefix = "${var.project_name}-${var.environment}"
  
  common_tags = merge(
    var.additional_tags,
    {
      Environment = var.environment
      Project     = var.project_name
      ManagedBy   = "Terraform"
      Module      = "compute"
    }
  )
  
  # Environment-specific configurations
  environment_config = {
    dev = {
      instance_type      = "t3.micro"
      min_size          = 1
      max_size          = 3
      desired_capacity  = 1
    }
    staging = {
      instance_type      = "t3.small"
      min_size          = 2
      max_size          = 6
      desired_capacity  = 2
    }
    prod = {
      instance_type      = "t3.medium"
      min_size          = 3
      max_size          = 15
      desired_capacity  = 3
    }
  }
  
  # Use environment-specific values or fallback to variables
  final_instance_type     = lookup(local.environment_config[var.environment], "instance_type", var.instance_type)
  final_min_size         = lookup(local.environment_config[var.environment], "min_size", var.min_size)
  final_max_size         = lookup(local.environment_config[var.environment], "max_size", var.max_size)
  final_desired_capacity = lookup(local.environment_config[var.environment], "desired_capacity", var.desired_capacity)
}

#------------------------------------------------------------------------------
# Security Groups
#------------------------------------------------------------------------------
# Security group for web servers
resource "aws_security_group" "web_servers" {
  name_prefix = "${local.name_prefix}-web-sg"
  vpc_id      = var.vpc_id

  # HTTP access from load balancer
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]  # Only from VPC
    description = "HTTP from VPC"
  }

  # HTTPS access from load balancer
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"]  # Only from VPC
    description = "HTTPS from VPC"
  }

  # SSH access from bastion (if enabled)
  dynamic "ingress" {
    for_each = var.enable_bastion ? [1] : []
    content {
      from_port       = 22
      to_port         = 22
      protocol        = "tcp"
      security_groups = [aws_security_group.bastion[0].id]
      description     = "SSH from bastion"
    }
  }

  # Outbound internet access
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All outbound traffic"
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-web-sg"
      Type = "WebServers"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

# Security group for bastion host
resource "aws_security_group" "bastion" {
  count = var.enable_bastion ? 1 : 0
  
  name_prefix = "${local.name_prefix}-bastion-sg"
  vpc_id      = var.vpc_id

  # SSH access
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.allowed_ssh_cidrs
    description = "SSH access"
  }

  # Outbound internet access
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "All outbound traffic"
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-bastion-sg"
      Type = "BastionHost"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

#------------------------------------------------------------------------------
# IAM Role for EC2 Instances
#------------------------------------------------------------------------------
resource "aws_iam_role" "ec2_role" {
  count = var.create_iam_role ? 1 : 0
  
  name = "${local.name_prefix}-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

# IAM policies for EC2 instances
resource "aws_iam_role_policy" "ec2_policy" {
  count = var.create_iam_role ? 1 : 0
  
  name = "${local.name_prefix}-ec2-policy"
  role = aws_iam_role.ec2_role[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "cloudwatch:PutMetricData",
          "cloudwatch:GetMetricStatistics",
          "cloudwatch:ListMetrics",
          "ec2:DescribeVolumes",
          "ec2:DescribeTags",
          "ec2:DescribeInstances",
          "logs:PutLogEvents",
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:DescribeLogStreams",
          "logs:DescribeLogGroups"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject"
        ]
        Resource = [
          "arn:aws:s3:::${var.project_name}-*/*"
        ]
      }
    ]
  })
}

# Attach AWS managed policies
resource "aws_iam_role_policy_attachment" "ssm_managed_instance_core" {
  count = var.create_iam_role ? 1 : 0
  
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  role       = aws_iam_role.ec2_role[0].name
}

resource "aws_iam_role_policy_attachment" "cloudwatch_agent_server_policy" {
  count = var.create_iam_role ? 1 : 0
  
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
  role       = aws_iam_role.ec2_role[0].name
}

# Instance profile
resource "aws_iam_instance_profile" "ec2_profile" {
  count = var.create_iam_role ? 1 : 0
  
  name = "${local.name_prefix}-ec2-profile"
  role = aws_iam_role.ec2_role[0].name

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# Launch Template
#------------------------------------------------------------------------------
resource "aws_launch_template" "web_servers" {
  name_prefix   = "${local.name_prefix}-web-lt"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = local.final_instance_type
  key_name      = var.key_pair_name != "" ? var.key_pair_name : null

  vpc_security_group_ids = concat(
    [aws_security_group.web_servers.id],
    var.additional_security_group_ids
  )

  # IAM instance profile
  dynamic "iam_instance_profile" {
    for_each = var.create_iam_role ? [1] : []
    content {
      name = aws_iam_instance_profile.ec2_profile[0].name
    }
  }

  # Root volume configuration
  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_type = var.root_volume_type
      volume_size = var.root_volume_size
      encrypted   = var.root_volume_encrypted
      throughput  = var.root_volume_type == "gp3" ? 125 : null
      iops        = var.root_volume_type == "gp3" ? 3000 : null
      
      delete_on_termination = true
    }
  }

  # Monitoring
  monitoring {
    enabled = var.enable_monitoring
  }

  # User data
  user_data = base64encode(templatefile("${path.root}/scripts/user-data.sh", {
    environment = var.environment
    project     = var.project_name
  }))

  # Metadata options for enhanced security
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "enabled"
  }

  # Network interface settings
  network_interfaces {
    associate_public_ip_address = var.associate_public_ip_address
    delete_on_termination      = true
    device_index              = 0
    security_groups           = concat(
      [aws_security_group.web_servers.id],
      var.additional_security_group_ids
    )
  }

  tag_specifications {
    resource_type = "instance"
    tags = merge(
      local.common_tags,
      {
        Name = "${local.name_prefix}-web-server"
        Type = "WebServer"
      }
    )
  }

  tag_specifications {
    resource_type = "volume"
    tags = merge(
      local.common_tags,
      {
        Name = "${local.name_prefix}-web-server-volume"
        Type = "WebServerVolume"
      }
    )
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-web-lt"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

#------------------------------------------------------------------------------
# Auto Scaling Group
#------------------------------------------------------------------------------
resource "aws_autoscaling_group" "web_servers" {
  name                = "${local.name_prefix}-web-asg"
  vpc_zone_identifier = var.private_subnet_ids
  target_group_arns   = var.target_group_arns
  health_check_type   = var.health_check_type
  health_check_grace_period = var.health_check_grace_period

  min_size         = local.final_min_size
  max_size         = local.final_max_size
  desired_capacity = local.final_desired_capacity

  # Use launch template
  launch_template {
    id      = aws_launch_template.web_servers.id
    version = "$Latest"
  }

  # Instance refresh configuration
  dynamic "instance_refresh" {
    for_each = var.enable_instance_refresh ? [1] : []
    content {
      strategy = "Rolling"
      preferences {
        min_healthy_percentage = 50
        instance_warmup       = 300
        checkpoint_delay      = 600
      }
      triggers = ["tag"]
    }
  }

  # Termination policies
  termination_policies = ["OldestLaunchTemplate", "OldestInstance"]

  # Enable instance protection for prod
  enabled_metrics = [
    "GroupMinSize",
    "GroupMaxSize",
    "GroupDesiredCapacity",
    "GroupInServiceInstances",
    "GroupTotalInstances"
  ]

  tag {
    key                 = "Name"
    value               = "${local.name_prefix}-web-asg"
    propagate_at_launch = false
  }

  dynamic "tag" {
    for_each = local.common_tags
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    create_before_destroy = true
    ignore_changes       = [desired_capacity]
  }
}

#------------------------------------------------------------------------------
# Auto Scaling Policies
#------------------------------------------------------------------------------
# Scale up policy
resource "aws_autoscaling_policy" "scale_up" {
  name                   = "${local.name_prefix}-scale-up"
  scaling_adjustment     = var.scale_up_adjustment
  adjustment_type        = "ChangeInCapacity"
  cooldown              = 300
  autoscaling_group_name = aws_autoscaling_group.web_servers.name
  policy_type           = "SimpleScaling"
}

# Scale down policy
resource "aws_autoscaling_policy" "scale_down" {
  name                   = "${local.name_prefix}-scale-down"
  scaling_adjustment     = var.scale_down_adjustment
  adjustment_type        = "ChangeInCapacity"
  cooldown              = 300
  autoscaling_group_name = aws_autoscaling_group.web_servers.name
  policy_type           = "SimpleScaling"
}

#------------------------------------------------------------------------------
# CloudWatch Alarms
#------------------------------------------------------------------------------
# CPU high alarm
resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "${local.name_prefix}-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "300"
  statistic           = "Average"
  threshold           = var.cpu_high_threshold
  alarm_description   = "This metric monitors ec2 cpu utilization"
  alarm_actions       = [aws_autoscaling_policy.scale_up.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.web_servers.name
  }

  tags = local.common_tags
}

# CPU low alarm
resource "aws_cloudwatch_metric_alarm" "cpu_low" {
  alarm_name          = "${local.name_prefix}-cpu-low"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "300"
  statistic           = "Average"
  threshold           = var.cpu_low_threshold
  alarm_description   = "This metric monitors ec2 cpu utilization"
  alarm_actions       = [aws_autoscaling_policy.scale_down.arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.web_servers.name
  }

  tags = local.common_tags
}

#------------------------------------------------------------------------------
# Bastion Host
#------------------------------------------------------------------------------
resource "aws_instance" "bastion" {
  count = var.enable_bastion ? 1 : 0

  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.bastion_instance_type
  key_name               = var.key_pair_name != "" ? var.key_pair_name : null
  subnet_id              = var.public_subnet_ids[0]
  vpc_security_group_ids = [aws_security_group.bastion[0].id]

  # IAM instance profile
  iam_instance_profile = var.create_iam_role ? aws_iam_instance_profile.ec2_profile[0].name : null

  # Enable detailed monitoring
  monitoring = var.enable_monitoring

  # Root volume configuration
  root_block_device {
    volume_type = "gp3"
    volume_size = 10
    encrypted   = true
    tags = merge(
      local.common_tags,
      {
        Name = "${local.name_prefix}-bastion-volume"
      }
    )
  }

  # User data for bastion
  user_data = base64encode(<<-EOF
              #!/bin/bash
              yum update -y
              yum install -y htop tmux
              
              # Install AWS CLI v2
              curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
              unzip awscliv2.zip
              ./aws/install
              
              # Configure motd
              cat > /etc/motd << 'MOTD'
              
              ================================
              🛡️  BASTION HOST - ${upper(var.environment)}
              ================================
              
              This is a bastion host for secure access to private resources.
              
              Environment: ${var.environment}
              Project: ${var.project_name}
              
              Please follow security best practices:
              - Use SSH key forwarding
              - Don't store sensitive data here
              - Keep sessions short
              
              ================================
              MOTD
              
              # Log successful completion
              echo "$(date): Bastion host setup completed" >> /var/log/bootstrap.log
              EOF
  )

  tags = merge(
    local.common_tags,
    {
      Name = "${local.name_prefix}-bastion"
      Type = "BastionHost"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}