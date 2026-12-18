mock_provider "aws" {}

run "nat_mode_none" {
  variables {
    name             = "nat-none"
    vpc_cidr         = "10.0.0.0/16"
    nat_gateway_mode = "none"
    public_subnets = {
      a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
    }
    private_subnets = {
      a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
    }
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 0 && length(aws_eip.nat) == 0
    error_message = "none mode must create zero NAT Gateways and zero EIPs."
  }

  assert {
    condition     = length(output.nat_gateway_ids) == 0 && length(output.nat_eip_allocation_ids) == 0
    error_message = "NAT outputs must be empty in none mode."
  }
}

run "nat_mode_single_default_subnet_and_managed_eip" {
  variables {
    name             = "nat-single-default"
    vpc_cidr         = "10.0.0.0/16"
    nat_gateway_mode = "single"
    public_subnets = {
      pub-b = { cidr_block = "10.0.2.0/24", availability_zone = "us-east-1b" }
      pub-a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
    }
    private_subnets = {
      priv-a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
      priv-b = { cidr_block = "10.0.12.0/24", availability_zone = "us-east-1b" }
    }
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 1 && length(aws_eip.nat) == 1
    error_message = "single mode without BYO EIP must create 1 NAT Gateway and 1 EIP."
  }

  assert {
    condition     = aws_nat_gateway.this["single"].subnet_id == aws_subnet.public["pub-a"].id
    error_message = "single mode should default to the lexicographically first public subnet key (pub-a)."
  }

  assert {
    condition     = aws_eip.nat["single"].domain == "vpc"
    error_message = "NAT EIP must use domain = vpc."
  }

  assert {
    condition     = output.nat_eip_allocation_ids["single"] == aws_eip.nat["single"].id
    error_message = "Resolved NAT EIP allocation ID should match module-managed EIP."
  }
}

run "nat_mode_single_custom_subnet_and_byo_eip" {
  variables {
    name                          = "nat-single-byo"
    vpc_cidr                      = "10.0.0.0/16"
    nat_gateway_mode              = "single"
    single_nat_gateway_subnet_key = "pub-b"
    nat_eip_allocation_ids = {
      single = "eipalloc-0123456789abcdef0"
    }
    public_subnets = {
      pub-a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
      pub-b = { cidr_block = "10.0.2.0/24", availability_zone = "us-east-1b" }
    }
    private_subnets = {
      priv-a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
    }
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 1 && length(aws_eip.nat) == 0
    error_message = "single mode with BYO EIP must create 1 NAT Gateway and 0 module-managed EIPs."
  }

  assert {
    condition     = aws_nat_gateway.this["single"].subnet_id == aws_subnet.public["pub-b"].id
    error_message = "NAT Gateway must be placed in single_nat_gateway_subnet_key."
  }

  assert {
    condition     = aws_nat_gateway.this["single"].allocation_id == "eipalloc-0123456789abcdef0"
    error_message = "NAT Gateway must use caller-provided BYO EIP allocation ID."
  }

  assert {
    condition     = output.nat_eip_allocation_ids["single"] == "eipalloc-0123456789abcdef0"
    error_message = "Output nat_eip_allocation_ids must report caller-provided allocation ID."
  }
}

run "nat_mode_per_az_mixed_eips" {
  variables {
    name               = "nat-per-az"
    vpc_cidr           = "10.0.0.0/16"
    availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]
    nat_gateway_mode   = "per_az"
    nat_eip_allocation_ids = {
      "us-east-1b" = "eipalloc-abcdef0123456789a"
    }
    public_subnets = {
      pub-a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
      pub-b = { cidr_block = "10.0.2.0/24", availability_zone = "us-east-1b" }
      pub-c = { cidr_block = "10.0.3.0/24", availability_zone = "us-east-1c" }
    }
    private_subnets = {
      priv-a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
      priv-b = { cidr_block = "10.0.12.0/24", availability_zone = "us-east-1b" }
      priv-c = { cidr_block = "10.0.13.0/24", availability_zone = "us-east-1c" }
    }
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 3 && length(aws_eip.nat) == 2
    error_message = "per_az with 1 BYO EIP across 3 AZs must create 3 NAT Gateways and 2 module-managed EIPs."
  }

  assert {
    condition     = aws_nat_gateway.this["us-east-1b"].allocation_id == "eipalloc-abcdef0123456789a"
    error_message = "us-east-1b NAT Gateway must use BYO EIP."
  }

  assert {
    condition     = aws_nat_gateway.this["us-east-1a"].allocation_id == aws_eip.nat["us-east-1a"].id && aws_nat_gateway.this["us-east-1c"].allocation_id == aws_eip.nat["us-east-1c"].id
    error_message = "AZs without BYO EIPs must use module-managed EIPs."
  }
}
