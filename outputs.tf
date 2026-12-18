output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "vpc_arn" {
  description = "ARN of the VPC."
  value       = aws_vpc.this.arn
}

output "vpc_cidr_block" {
  description = "Primary IPv4 CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "default_security_group_id" {
  description = "ID of the managed default security group, or null when manage_default_security_group = false."
  value       = var.manage_default_security_group ? aws_default_security_group.this["default"].id : null
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway, or null when no public subnets are configured."
  value       = local.create_internet_gateway ? aws_internet_gateway.this["igw"].id : null
}

output "internet_gateway_arn" {
  description = "ARN of the Internet Gateway, or null when no public subnets are configured."
  value       = local.create_internet_gateway ? aws_internet_gateway.this["igw"].arn : null
}

output "configured_availability_zones" {
  description = "Sorted list of effective Availability Zones configured for the VPC."
  value       = local.configured_azs_sorted
}

output "public_subnets" {
  description = "Map of public subnet attributes keyed by input key."
  value = {
    for k, s in aws_subnet.public : k => {
      id                   = s.id
      arn                  = s.arn
      cidr_block           = s.cidr_block
      availability_zone    = s.availability_zone
      availability_zone_id = s.availability_zone_id
    }
  }
}

output "private_subnets" {
  description = "Map of private subnet attributes keyed by input key."
  value = {
    for k, s in aws_subnet.private : k => {
      id                   = s.id
      arn                  = s.arn
      cidr_block           = s.cidr_block
      availability_zone    = s.availability_zone
      availability_zone_id = s.availability_zone_id
    }
  }
}

output "database_subnets" {
  description = "Map of database subnet attributes keyed by input key."
  value = {
    for k, s in aws_subnet.database : k => {
      id                   = s.id
      arn                  = s.arn
      cidr_block           = s.cidr_block
      availability_zone    = s.availability_zone
      availability_zone_id = s.availability_zone_id
    }
  }
}

output "public_subnet_ids" {
  description = "List of public subnet IDs sorted deterministically by input key."
  value       = [for k in local.public_subnet_keys_sorted : aws_subnet.public[k].id]
}

output "private_subnet_ids" {
  description = "List of private subnet IDs sorted deterministically by input key."
  value       = [for k in local.private_subnet_keys_sorted : aws_subnet.private[k].id]
}

output "database_subnet_ids" {
  description = "List of database subnet IDs sorted deterministically by input key."
  value       = [for k in local.database_subnet_keys_sorted : aws_subnet.database[k].id]
}

output "public_subnet_cidrs" {
  description = "List of public subnet CIDR blocks sorted deterministically by input key."
  value       = [for k in local.public_subnet_keys_sorted : aws_subnet.public[k].cidr_block]
}

output "private_subnet_cidrs" {
  description = "List of private subnet CIDR blocks sorted deterministically by input key."
  value       = [for k in local.private_subnet_keys_sorted : aws_subnet.private[k].cidr_block]
}

output "database_subnet_cidrs" {
  description = "List of database subnet CIDR blocks sorted deterministically by input key."
  value       = [for k in local.database_subnet_keys_sorted : aws_subnet.database[k].cidr_block]
}

output "public_route_table_id" {
  description = "ID of the public route table, or null when no public subnets are configured."
  value       = length(var.public_subnets) > 0 ? aws_route_table.public["public"].id : null
}

output "private_route_table_ids" {
  description = "Map of Availability Zone to private route table ID."
  value       = { for az, rt in aws_route_table.private : az => rt.id }
}

output "database_route_table_id" {
  description = "ID of the database route table, or null when no database subnets are configured."
  value       = length(var.database_subnets) > 0 ? aws_route_table.database["database"].id : null
}

output "nat_gateway_ids" {
  description = "Map of NAT Gateway key ('single' or Availability Zone) to NAT Gateway ID."
  value       = { for k, nat in aws_nat_gateway.this : k => nat.id }
}

output "nat_gateway_public_ips" {
  description = "Map of NAT Gateway key ('single' or Availability Zone) to NAT Gateway public IP address."
  value       = { for k, nat in aws_nat_gateway.this : k => nat.public_ip }
}

output "nat_eip_allocation_ids" {
  description = "Map of NAT Gateway key ('single' or Availability Zone) to resolved Elastic IP allocation ID."
  value = {
    for k in sort(keys(local.nat_gateways)) : k => (
      contains(keys(var.nat_eip_allocation_ids), k)
      ? var.nat_eip_allocation_ids[k]
      : aws_eip.nat[k].id
    )
  }
}
