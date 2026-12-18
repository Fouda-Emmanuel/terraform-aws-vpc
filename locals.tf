locals {
  configured_azs = toset(
    length(var.availability_zones) > 0 ? var.availability_zones : concat(
      [for s in var.public_subnets : s.availability_zone],
      [for s in var.private_subnets : s.availability_zone],
      [for s in var.database_subnets : s.availability_zone]
    )
  )

  configured_azs_sorted = sort(tolist(local.configured_azs))

  create_internet_gateway = length(var.public_subnets) > 0

  public_subnet_keys_sorted   = sort(keys(var.public_subnets))
  private_subnet_keys_sorted  = sort(keys(var.private_subnets))
  database_subnet_keys_sorted = sort(keys(var.database_subnets))

  private_subnet_azs = toset([for s in var.private_subnets : s.availability_zone])

  # Grouped map avoids duplicate-key errors in none/single modes where multiple public subnets may share an AZ.
  public_subnet_keys_by_az = {
    for k, s in var.public_subnets : s.availability_zone => k...
  }

  single_nat_subnet_key = (
    var.nat_gateway_mode == "single"
    ? coalesce(var.single_nat_gateway_subnet_key, try(local.public_subnet_keys_sorted[0], null))
    : null
  )

  nat_gateways = (
    var.nat_gateway_mode == "single" && local.single_nat_subnet_key != null ? {
      single = {
        subnet_key = local.single_nat_subnet_key
        name       = "${var.name}-nat-single"
      }
      } : var.nat_gateway_mode == "per_az" ? {
      for az in local.configured_azs_sorted : az => {
        subnet_key = local.public_subnet_keys_by_az[az][0]
        name       = "${var.name}-nat-${az}"
      }
    } : {}
  )

  nat_eips_to_create = {
    for k, v in local.nat_gateways : k => v
    if !contains(keys(var.nat_eip_allocation_ids), k)
  }
}
