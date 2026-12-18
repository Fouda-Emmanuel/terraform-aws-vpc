output "vpc_id" {
  description = "ID of the created VPC."
  value       = module.vpc.vpc_id
}

output "default_security_group_id" {
  description = "ID of the locked-down default security group."
  value       = module.vpc.default_security_group_id
}

output "public_subnet_ids" {
  description = "List of public subnet IDs."
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "List of private subnet IDs."
  value       = module.vpc.private_subnet_ids
}

output "database_subnet_ids" {
  description = "List of database subnet IDs."
  value       = module.vpc.database_subnet_ids
}

output "nat_gateway_ids" {
  description = "Map of Availability Zone to NAT Gateway ID."
  value       = module.vpc.nat_gateway_ids
}

output "nat_eip_allocation_ids" {
  description = "Map of Availability Zone to Elastic IP allocation ID."
  value       = module.vpc.nat_eip_allocation_ids
}
