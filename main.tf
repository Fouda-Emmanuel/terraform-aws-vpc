#trivy:ignore:AVD-AWS-0178 - VPC Flow Logs are intentionally deferred from v1; consumers may attach aws_flow_log externally using output.vpc_id.
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = var.enable_dns_support
  enable_dns_hostnames = var.enable_dns_hostnames
  instance_tenancy     = var.instance_tenancy

  tags = merge(
    {
      Name = var.name
    },
    var.tags,
    var.vpc_tags,
  )
}

# Lock down the VPC default security group by omitting all ingress and egress rules.
resource "aws_default_security_group" "this" {
  for_each = var.manage_default_security_group ? toset(["default"]) : toset([])

  vpc_id = aws_vpc.this.id

  tags = merge(
    {
      Name = "${var.name}-default-sg"
    },
    var.tags,
  )
}

resource "aws_internet_gateway" "this" {
  for_each = local.create_internet_gateway ? toset(["igw"]) : toset([])

  vpc_id = aws_vpc.this.id

  tags = merge(
    {
      Name = "${var.name}-igw"
    },
    var.tags,
  )
}

resource "aws_eip" "nat" {
  for_each = local.nat_eips_to_create

  domain = "vpc"

  tags = merge(
    {
      Name = "${each.value.name}-eip"
    },
    var.tags,
  )

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "this" {
  for_each = local.nat_gateways

  allocation_id = (
    contains(keys(var.nat_eip_allocation_ids), each.key)
    ? var.nat_eip_allocation_ids[each.key]
    : aws_eip.nat[each.key].id
  )
  subnet_id         = aws_subnet.public[each.value.subnet_key].id
  connectivity_type = "public"

  tags = merge(
    {
      Name = each.value.name
    },
    var.tags,
  )

  depends_on = [aws_internet_gateway.this]
}

resource "aws_route_table" "public" {
  for_each = length(var.public_subnets) > 0 ? toset(["public"]) : toset([])

  vpc_id = aws_vpc.this.id

  tags = merge(
    {
      Name = "${var.name}-public-rt"
    },
    var.tags,
  )
}

resource "aws_route" "public_internet" {
  for_each = length(var.public_subnets) > 0 ? toset(["public"]) : toset([])

  route_table_id         = aws_route_table.public["public"].id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this["igw"].id
}

# Private route tables remain keyed by AZ across all NAT modes so switching modes
# only adds, updates, or removes aws_route.private_nat without replacing route tables.
resource "aws_route_table" "private" {
  for_each = local.private_subnet_azs

  vpc_id = aws_vpc.this.id

  tags = merge(
    {
      Name = "${var.name}-private-rt-${each.key}"
    },
    var.tags,
  )
}

resource "aws_route" "private_nat" {
  for_each = var.nat_gateway_mode == "none" ? toset([]) : local.private_subnet_azs

  route_table_id         = aws_route_table.private[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id = (
    var.nat_gateway_mode == "single"
    ? aws_nat_gateway.this["single"].id
    : aws_nat_gateway.this[each.key].id
  )
}

# Database subnets intentionally remain isolated from the internet (no 0.0.0.0/0 route).
resource "aws_route_table" "database" {
  for_each = length(var.database_subnets) > 0 ? toset(["database"]) : toset([])

  vpc_id = aws_vpc.this.id

  tags = merge(
    {
      Name = "${var.name}-database-rt"
    },
    var.tags,
  )
}
