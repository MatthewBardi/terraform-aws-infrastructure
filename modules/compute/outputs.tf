#------------------------------------------------------------------------------
# Launch Template Outputs
#------------------------------------------------------------------------------
output "launch_template_id" {
  description = "ID of the launch template"
  value       = aws_launch_template.web_servers.id
}

output "launch_template_arn" {
  description = "ARN of the launch template"
  value       = aws_launch_template.web_servers.arn
}

output "launch_template_name" {
  description = "Name of the launch template"
  value       = aws_launch_template.web_servers.name
}

output "launch_template_latest_version" {
  description = "Latest version of the launch template"
  value       = aws_launch_template.web_servers.latest_version
}

#------------------------------------------------------------------------------
# Auto Scaling Group Outputs
#------------------------------------------------------------------------------
output "autoscaling_group_id" {
  description = "ID of the Auto Scaling Group"
  value       = aws_autoscaling_group.web_servers.id
}

output "autoscaling_group_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.web_servers.name
}

output "autoscaling_group_arn" {
  description = "ARN of the Auto Scaling Group"
  value       = aws_autoscaling_group.web_servers.arn
}

output "autoscaling_group_min_size" {
  description = "Minimum size of the Auto Scaling Group"
  value       = aws_autoscaling_group.web_servers.min_size
}

output "autoscaling_group_max_size" {
  description = "Maximum size of the Auto Scaling Group"
  value       = aws_autoscaling_group.web_servers.max_size
}

output "autoscaling_group_desired_capacity" {
  description = "Desired capacity of the Auto Scaling Group"
  value       = aws_autoscaling_group.web_servers.desired_capacity
}

output "autoscaling_group_availability_zones" {
  description = "Availability zones used by the Auto Scaling Group"
  value       = aws_autoscaling_group.web_servers.availability_zones
}

output "autoscaling_group_vpc_zone_identifier" {
  description = "VPC zone identifier (subnet IDs) used by the Auto Scaling Group"
  value       = aws_autoscaling_group.web_servers.vpc_zone_identifier
}

#------------------------------------------------------------------------------
# Security Group Outputs
#------------------------------------------------------------------------------
output "web_security_group_id" {
  description = "ID of the web servers security group"
  value       = aws_security_group.web_servers.id
}

output "web_security_group_arn" {
  description = "ARN of the web servers security group"
  value       = aws_security_group.web_servers.arn
}

output "web_security_group_name" {
  description = "Name of the web servers security group"
  value       = aws_security_group.web_servers.name
}

output "bastion_security_group_id" {
  description = "ID of the bastion host security group"
  value       = var.enable_bastion ? aws_security_group.bastion[0].id : null
}

output "bastion_security_group_arn" {
  description = "ARN of the bastion host security group"
  value       = var.enable_bastion ? aws_security_group.bastion[0].arn : null
}

#------------------------------------------------------------------------------
# IAM Outputs
#------------------------------------------------------------------------------
output "ec2_iam_role_name" {
  description = "Name of the EC2 IAM role"
  value       = var.create_iam_role ? aws_iam_role.ec2_role[0].name : null
}

output "ec2_iam_role_arn" {
  description = "ARN of the EC2 IAM role"
  value       = var.create_iam_role ? aws_iam_role.ec2_role[0].arn : null
}

output "ec2_instance_profile_name" {
  description = "Name of the EC2 instance profile"
  value       = var.create_iam_role ? aws_iam_instance_profile.ec2_profile[0].name : null
}

output "ec2_instance_profile_arn" {
  description = "ARN of the EC2 instance profile"
  value       = var.create_iam_role ? aws_iam_instance_profile.ec2_profile[0].arn : null
}

#------------------------------------------------------------------------------
# Auto Scaling Policy Outputs
#------------------------------------------------------------------------------
output "scale_up_policy_arn" {
  description = "ARN of the scale up policy"
  value       = aws_autoscaling_policy.scale_up.arn
}

output "scale_down_policy_arn" {
  description = "ARN of the scale down policy"
  value       = aws_autoscaling_policy.scale_down.arn
}

#------------------------------------------------------------------------------
# CloudWatch Alarm Outputs
#------------------------------------------------------------------------------
output "cpu_high_alarm_arn" {
  description = "ARN of the CPU high alarm"
  value       = aws_cloudwatch_metric_alarm.cpu_high.arn
}

output "cpu_low_alarm_arn" {
  description = "ARN of the CPU low alarm"
  value       = aws_cloudwatch_metric_alarm.cpu_low.arn
}

#------------------------------------------------------------------------------
# Bastion Host Outputs
#------------------------------------------------------------------------------
output "bastion_instance_id" {
  description = "ID of the bastion instance"
  value       = var.enable_bastion ? aws_instance.bastion[0].id : null
}

output "bastion_instance_arn" {
  description = "ARN of the bastion instance"
  value       = var.enable_bastion ? aws_instance.bastion[0].arn : null
}

output "bastion_public_ip" {
  description = "Public IP of the bastion instance"
  value       = var.enable_bastion ? aws_instance.bastion[0].public_ip : null
}

output "bastion_public_dns" {
  description = "Public DNS name of the bastion instance"
  value       = var.enable_bastion ? aws_instance.bastion[0].public_dns : null
}

output "bastion_private_ip" {
  description = "Private IP of the bastion instance"
  value       = var.enable_bastion ? aws_instance.bastion[0].private_ip : null
}

#------------------------------------------------------------------------------
# AMI Information
#------------------------------------------------------------------------------
output "ami_id" {
  description = "ID of the AMI used for instances"
  value       = data.aws_ami.amazon_linux.id
}

output "ami_name" {
  description = "Name of the AMI used for instances"
  value       = data.aws_ami.amazon_linux.name
}

output "ami_description" {
  description = "Description of the AMI used for instances"
  value       = data.aws_ami.amazon_linux.description
}

#------------------------------------------------------------------------------
# Instance Configuration Summary
#------------------------------------------------------------------------------
output "instance_configuration" {
  description = "Summary of instance configuration"
  value = {
    environment           = var.environment
    instance_type        = local.final_instance_type
    min_size            = local.final_min_size
    max_size            = local.final_max_size
    desired_capacity    = local.final_desired_capacity
    health_check_type   = var.health_check_type
    monitoring_enabled  = var.enable_monitoring
    bastion_enabled     = var.enable_bastion
    iam_role_created    = var.create_iam_role
    root_volume_size    = var.root_volume_size
    root_volume_type    = var.root_volume_type
    root_volume_encrypted = var.root_volume_encrypted
  }
}

#------------------------------------------------------------------------------
# Computed Values
#------------------------------------------------------------------------------
output "total_subnets_used" {
  description = "Number of subnets used by the Auto Scaling Group"
  value       = length(var.private_subnet_ids)
}

output "security_groups_attached" {
  description = "List of security group IDs attached to instances"
  value = concat(
    [aws_security_group.web_servers.id],
    var.additional_security_group_ids
  )
}

output "environment_scaling_config" {
  description = "Environment-specific scaling configuration applied"
  value = {
    config_source = "environment_defaults"
    instance_type = local.final_instance_type
    min_size     = local.final_min_size
    max_size     = local.final_max_size
    desired      = local.final_desired_capacity
  }
}