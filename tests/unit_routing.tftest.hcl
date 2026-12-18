mock_provider "aws" {}

run "routing_none_and_database_isolation" {
  variables {
    name             = "routing-none"
    vpc_cidr         = "10.0.0.0/16"
    nat_gateway_mode = "none"
    public_subnets = {
      pub-a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
    }
    private_subnets = {
      priv-a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
    }
    database_subnets = {
      db-a = { cidr_block = "10.0.21.0/24", availability_zone = "us-east-1a" }
      db-b = { cidr_block = "10.0.22.0/24", availability_zone = "us-east-1b" }
    }
  }

  assert {
    condition     = aws_route.public_internet["public"].destination_cidr_block == "0.0.0.0/0" && aws_route.public_internet["public"].gateway_id == aws_internet_gateway.this["igw"].id
    error_message = "Public route table must route 0.0.0.0/0 to Internet Gateway."
  }

  assert {
    condition     = length(aws_route.private_nat) == 0 && length(aws_route_table.private) == 1
    error_message = "Private route table exists per AZ but must have no NAT route in none mode."
  }

  assert {
    condition     = length(aws_route_table.database) == 1 && length(aws_route_table_association.database) == 2
    error_message = "Database subnets must share the isolated database route table."
  }
}

run "routing_single_nat_across_multiple_azs" {
  variables {
    name             = "routing-single"
    vpc_cidr         = "10.0.0.0/16"
    nat_gateway_mode = "single"
    public_subnets = {
      pub-a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
    }
    private_subnets = {
      priv-a1 = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
      priv-a2 = { cidr_block = "10.0.12.0/24", availability_zone = "us-east-1a" }
      priv-b1 = { cidr_block = "10.0.13.0/24", availability_zone = "us-east-1b" }
    }
  }

  assert {
    condition     = length(aws_route_table.private) == 2 && length(aws_route.private_nat) == 2
    error_message = "Should create one private route table and NAT route per distinct private AZ."
  }

  assert {
    condition     = aws_route.private_nat["us-east-1a"].nat_gateway_id == aws_nat_gateway.this["single"].id && aws_route.private_nat["us-east-1b"].nat_gateway_id == aws_nat_gateway.this["single"].id
    error_message = "All private AZ route tables must point to the single NAT Gateway."
  }

  assert {
    condition     = aws_route_table_association.private["priv-a1"].route_table_id == aws_route_table.private["us-east-1a"].id && aws_route_table_association.private["priv-a2"].route_table_id == aws_route_table.private["us-east-1a"].id
    error_message = "Multiple private subnets in the same AZ must associate with that AZ's private route table."
  }
}

run "routing_per_az_matches_local_nat" {
  variables {
    name               = "routing-per-az"
    vpc_cidr           = "10.0.0.0/16"
    availability_zones = ["us-east-1a", "us-east-1b"]
    nat_gateway_mode   = "per_az"
    public_subnets = {
      pub-a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
      pub-b = { cidr_block = "10.0.2.0/24", availability_zone = "us-east-1b" }
    }
    private_subnets = {
      priv-a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
      priv-b = { cidr_block = "10.0.12.0/24", availability_zone = "us-east-1b" }
    }
    database_subnets = {
      db-a = { cidr_block = "10.0.21.0/24", availability_zone = "us-east-1a" }
    }
  }

  assert {
    condition     = aws_route.private_nat["us-east-1a"].nat_gateway_id == aws_nat_gateway.this["us-east-1a"].id && aws_route.private_nat["us-east-1b"].nat_gateway_id == aws_nat_gateway.this["us-east-1b"].id
    error_message = "Each private AZ route table must route to its matching AZ NAT Gateway."
  }

  assert {
    condition     = aws_route_table_association.database["db-a"].route_table_id == aws_route_table.database["database"].id
    error_message = "Database subnet must associate with database route table."
  }
}
