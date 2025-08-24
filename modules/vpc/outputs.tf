#------------------------------------------------------------------------------
# VPC Outputs
#------------------------------------------------------------------------------
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_arn" {
  description = "ARN of the VPC"
  value       = aws_vpc.main.arn
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "vpc_main_route_table_id" {
  description = "ID of the main route table associated with this VPC"
  value       = aws_vpc.main.main_route_table_id
}

output "vpc_default_network_acl_id" {
  description = "ID of the default network ACL"
  value       = aws_vpc.main.default_network_acl_id
}

output "vpc_default_security_group_id" {
  description = "ID of the security group created by default on VPC creation"
  value       = aws_vpc.main.default_security_group_id
}

#------------------------------------------------------------------------------
# Internet Gateway Outputs
#------------------------------------------------------------------------------
output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.main.id
}

output "internet_gateway_arn" {
  description = "ARN of the Internet Gateway"
  value       = aws_internet_gateway.main.arn
}

#------------------------------------------------------------------------------
# Public Subnet Outputs
#------------------------------------------------------------------------------
output "public_subnet_ids" {
  description = "List of IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "public_subnet_arns" {
  description = "List of ARNs of the public subnets"
  value       = aws_subnet.public[*].arn
}

output "public_subnet_cidr_blocks" {
  description = "List of CIDR blocks of the public subnets"
  value       = aws_subnet.public[*].cidr_block
}

output "public_subnet_availability_zones" {
  description = "List of availability zones of the public subnets"
  value       = aws_subnet.public[*].availability_zone
}

#------------------------------------------------------------------------------
# Private Subnet Outputs
#------------------------------------------------------------------------------
output "private_subnet_ids" {
  description = "List of IDs of the private subnets"
  value       = aws_subnet.private[*].id
}

output "private_subnet_arns" {
  description = "List of ARNs of the private subnets"
  value       = aws_subnet.private[*].arn
}

output "private_subnet_cidr_blocks" {
  description = "List of CIDR blocks of the private subnets"
  value       = aws_subnet.private[*].cidr_block
}

output "private_subnet_availability_zones" {
  description = "List of availability zones of the private subnets"
  value       = aws_subnet.private[*].availability_zone
}

#------------------------------------------------------------------------------
# NAT Gateway Outputs
#------------------------------------------------------------------------------
output "nat_gateway_ids" {
  description = "List of IDs of the NAT Gateways"
  value       = aws_nat_gateway.main[*].id
}

output "nat_gateway_public_ips" {
  description = "List of public Elastic IPs associated with the NAT Gateways"
  value       = aws_eip.nat[*].public_ip
}

output "elastic_ip_ids" {
  description = "List of IDs of the Elastic IPs for NAT Gateways"
  value       = aws_eip.nat[*].id
}

#------------------------------------------------------------------------------
# Route Table Outputs
#------------------------------------------------------------------------------
output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "private_route_table_ids" {
  description = "List of IDs of the private route tables"
  value       = aws_route_table.private[*].id
}

#------------------------------------------------------------------------------
# Flow Log Outputs
#------------------------------------------------------------------------------
output "vpc_flow_log_id" {
  description = "ID of the Flow Log resource"
  value       = aws_flow_log.vpc_flow_log.id
}

output "vpc_flow_log_cloudwatch_log_group_name" {
  description = "Name of the CloudWatch Log Group for VPC Flow Logs"
  value       = aws_cloudwatch_log_group.vpc_flow_log.name
}

#------------------------------------------------------------------------------
# Availability Zone Outputs
#------------------------------------------------------------------------------
output "availability_zones" {
  description = "List of availability zones used"
  value       = data.aws_availability_zones.available.names
}

output "availability_zones_count" {
  description = "Number of availability zones used"
  value       = length(data.aws_availability_zones.available.names)
}

#------------------------------------------------------------------------------
# Calculated Outputs
#------------------------------------------------------------------------------
output "public_subnet_count" {
  description = "Number of public subnets created"
  value       = length(aws_subnet.public)
}

output "private_subnet_count" {
  description = "Number of private subnets created"
  value       = length(aws_subnet.private)
}

output "nat_gateway_count" {
  description = "Number of NAT Gateways created"
  value       = length(aws_nat_gateway.main)
}

#------------------------------------------------------------------------------
# VPC Endpoint Outputs
#------------------------------------------------------------------------------
output "s3_vpc_endpoint_id" {
  description = "ID of the S3 VPC endpoint"
  value       = var.environment == "prod" ? aws_vpc_endpoint.s3[0].id : null
}

#------------------------------------------------------------------------------
# Network Configuration Summary
#------------------------------------------------------------------------------
output "network_configuration" {
  description = "Summary of network configuration"
  value = {
    environment                = var.environment
    vpc_id                    = aws_vpc.main.id
    vpc_cidr                  = aws_vpc.main.cidr_block
    public_subnets           = length(aws_subnet.public)
    private_subnets          = length(aws_subnet.private)
    availability_zones       = length(data.aws_availability_zones.available.names)
    nat_gateways_enabled     = var.enable_nat_gateway
    nat_gateways_count       = length(aws_nat_gateway.main)
    dns_hostnames_enabled    = var.enable_dns_hostnames
    dns_support_enabled      = var.enable_dns_support
    flow_logs_enabled        = true
    s3_endpoint_enabled      = var.environment == "prod"
  }
}