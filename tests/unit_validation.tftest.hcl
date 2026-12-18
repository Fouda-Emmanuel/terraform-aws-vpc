mock_provider "aws" {}

run "reject_empty_name" {
  command = plan
  variables {
    name     = "   "
    vpc_cidr = "10.0.0.0/16"
  }
  expect_failures = [var.name]
}

run "reject_invalid_vpc_cidr_syntax" {
  command = plan
  variables {
    name     = "bad-cidr"
    vpc_cidr = "not-a-cidr"
  }
  expect_failures = [var.vpc_cidr]
}

run "reject_noncanonical_vpc_cidr" {
  command = plan
  variables {
    name     = "noncanonical-vpc"
    vpc_cidr = "10.0.1.5/24"
  }
  expect_failures = [var.vpc_cidr]
}

run "reject_ipv6_vpc_cidr" {
  command = plan
  variables {
    name     = "ipv6-vpc"
    vpc_cidr = "2001:db8::/48"
  }
  expect_failures = [var.vpc_cidr]
}

run "reject_vpc_cidr_too_large" {
  command = plan
  variables {
    name     = "too-large-vpc"
    vpc_cidr = "10.0.0.0/15"
  }
  expect_failures = [var.vpc_cidr]
}

run "reject_vpc_cidr_too_small" {
  command = plan
  variables {
    name     = "too-small-vpc"
    vpc_cidr = "10.0.0.0/29"
  }
  expect_failures = [var.vpc_cidr]
}

run "reject_duplicate_availability_zones" {
  command = plan
  variables {
    name               = "dup-az"
    vpc_cidr           = "10.0.0.0/16"
    availability_zones = ["us-east-1a", "us-east-1a"]
  }
  expect_failures = [var.availability_zones]
}

run "reject_subnet_outside_vpc_cidr" {
  command = plan
  variables {
    name     = "outside-vpc"
    vpc_cidr = "10.0.0.0/16"
    public_subnets = {
      a = { cidr_block = "10.1.0.0/24", availability_zone = "us-east-1a" }
    }
  }
  expect_failures = [var.public_subnets]
}

run "reject_same_tier_subnet_overlap" {
  command = plan
  variables {
    name     = "same-overlap"
    vpc_cidr = "10.0.0.0/16"
    public_subnets = {
      a = { cidr_block = "10.0.0.0/24", availability_zone = "us-east-1a" }
      b = { cidr_block = "10.0.0.128/25", availability_zone = "us-east-1b" }
    }
  }
  expect_failures = [var.public_subnets]
}

run "reject_cross_tier_private_public_overlap" {
  command = plan
  variables {
    name     = "cross-priv-pub"
    vpc_cidr = "10.0.0.0/16"
    public_subnets = {
      a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
    }
    private_subnets = {
      a = { cidr_block = "10.0.1.0/25", availability_zone = "us-east-1a" }
    }
  }
  expect_failures = [var.private_subnets]
}

run "reject_cross_tier_database_overlap" {
  command = plan
  variables {
    name     = "cross-db"
    vpc_cidr = "10.0.0.0/16"
    private_subnets = {
      a = { cidr_block = "10.0.2.0/24", availability_zone = "us-east-1a" }
    }
    database_subnets = {
      a = { cidr_block = "10.0.2.0/24", availability_zone = "us-east-1a" }
    }
  }
  expect_failures = [var.database_subnets]
}

run "reject_subnet_az_not_in_availability_zones" {
  command = plan
  variables {
    name               = "bad-az-assign"
    vpc_cidr           = "10.0.0.0/16"
    availability_zones = ["us-east-1a", "us-east-1b"]
    database_subnets = {
      a = { cidr_block = "10.0.3.0/24", availability_zone = "us-east-1c" }
    }
  }
  expect_failures = [var.database_subnets]
}

run "reject_invalid_nat_gateway_mode" {
  command = plan
  variables {
    name             = "bad-nat-mode"
    vpc_cidr         = "10.0.0.0/16"
    nat_gateway_mode = "multi"
  }
  expect_failures = [var.nat_gateway_mode]
}

run "reject_single_nat_without_private_subnets" {
  command = plan
  variables {
    name             = "single-no-priv"
    vpc_cidr         = "10.0.0.0/16"
    nat_gateway_mode = "single"
    public_subnets = {
      a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
    }
  }
  expect_failures = [var.nat_gateway_mode]
}

run "reject_per_az_missing_private_subnet_in_az" {
  command = plan
  variables {
    name               = "per-az-missing-priv"
    vpc_cidr           = "10.0.0.0/16"
    availability_zones = ["us-east-1a", "us-east-1b"]
    nat_gateway_mode   = "per_az"
    public_subnets = {
      a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
      b = { cidr_block = "10.0.2.0/24", availability_zone = "us-east-1b" }
    }
    private_subnets = {
      a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
    }
  }
  expect_failures = [var.nat_gateway_mode]
}

run "reject_per_az_duplicate_public_subnet_in_az" {
  command = plan
  variables {
    name               = "per-az-dup-pub"
    vpc_cidr           = "10.0.0.0/16"
    availability_zones = ["us-east-1a"]
    nat_gateway_mode   = "per_az"
    public_subnets = {
      a1 = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
      a2 = { cidr_block = "10.0.2.0/24", availability_zone = "us-east-1a" }
    }
    private_subnets = {
      a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
    }
  }
  expect_failures = [var.nat_gateway_mode]
}

run "reject_single_nat_subnet_key_when_not_single_mode" {
  command = plan
  variables {
    name                          = "key-in-none"
    vpc_cidr                      = "10.0.0.0/16"
    nat_gateway_mode              = "none"
    single_nat_gateway_subnet_key = "a"
  }
  expect_failures = [var.single_nat_gateway_subnet_key]
}

run "reject_unknown_single_nat_subnet_key" {
  command = plan
  variables {
    name                          = "bad-subnet-key"
    vpc_cidr                      = "10.0.0.0/16"
    nat_gateway_mode              = "single"
    single_nat_gateway_subnet_key = "missing"
    public_subnets = {
      a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
    }
    private_subnets = {
      a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
    }
  }
  expect_failures = [var.single_nat_gateway_subnet_key]
}

run "accept_explicit_null_single_nat_subnet_key_in_none_mode" {
  command = plan
  variables {
    name                          = "null-key-none"
    vpc_cidr                      = "10.0.0.0/16"
    nat_gateway_mode              = "none"
    single_nat_gateway_subnet_key = null
    public_subnets = {
      a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
    }
    private_subnets = {
      a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
    }
  }
}

run "accept_explicit_null_single_nat_subnet_key_in_per_az_mode" {
  command = plan
  variables {
    name                          = "null-key-per-az"
    vpc_cidr                      = "10.0.0.0/16"
    availability_zones            = ["us-east-1a", "us-east-1b"]
    nat_gateway_mode              = "per_az"
    single_nat_gateway_subnet_key = null
    public_subnets = {
      a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
      b = { cidr_block = "10.0.2.0/24", availability_zone = "us-east-1b" }
    }
    private_subnets = {
      a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
      b = { cidr_block = "10.0.12.0/24", availability_zone = "us-east-1b" }
    }
  }
}

run "accept_explicit_null_single_nat_subnet_key_in_single_mode" {
  command = plan
  variables {
    name                          = "null-key-single"
    vpc_cidr                      = "10.0.0.0/16"
    nat_gateway_mode              = "single"
    single_nat_gateway_subnet_key = null
    public_subnets = {
      a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
      b = { cidr_block = "10.0.2.0/24", availability_zone = "us-east-1b" }
    }
    private_subnets = {
      a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
    }
  }
}

run "accept_valid_single_nat_subnet_key_in_single_mode" {
  command = plan
  variables {
    name                          = "valid-key-single"
    vpc_cidr                      = "10.0.0.0/16"
    nat_gateway_mode              = "single"
    single_nat_gateway_subnet_key = "b"
    public_subnets = {
      a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
      b = { cidr_block = "10.0.2.0/24", availability_zone = "us-east-1b" }
    }
    private_subnets = {
      a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
    }
  }
}

run "reject_nat_eip_keys_in_none_mode" {
  command = plan
  variables {
    name             = "eip-in-none"
    vpc_cidr         = "10.0.0.0/16"
    nat_gateway_mode = "none"
    nat_eip_allocation_ids = {
      single = "eipalloc-0123456789abcdef0"
    }
  }
  expect_failures = [var.nat_eip_allocation_ids]
}

run "reject_invalid_nat_eip_format" {
  command = plan
  variables {
    name             = "bad-eip-format"
    vpc_cidr         = "10.0.0.0/16"
    nat_gateway_mode = "single"
    nat_eip_allocation_ids = {
      single = "not-an-eip"
    }
    public_subnets = {
      a = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1a" }
    }
    private_subnets = {
      a = { cidr_block = "10.0.11.0/24", availability_zone = "us-east-1a" }
    }
  }
  expect_failures = [var.nat_eip_allocation_ids]
}

run "reject_dns_hostnames_without_dns_support" {
  command = plan
  variables {
    name                 = "bad-dns"
    vpc_cidr             = "10.0.0.0/16"
    enable_dns_support   = false
    enable_dns_hostnames = true
  }
  expect_failures = [var.enable_dns_hostnames]
}

run "accept_adjacent_non_overlapping_subnets" {
  command = plan
  variables {
    name     = "adjacent-ok"
    vpc_cidr = "10.0.0.0/16"
    public_subnets = {
      a = { cidr_block = "10.0.0.0/25", availability_zone = "us-east-1a" }
      b = { cidr_block = "10.0.0.128/25", availability_zone = "us-east-1b" }
    }
    private_subnets = {
      a = { cidr_block = "10.0.1.0/25", availability_zone = "us-east-1a" }
    }
    database_subnets = {
      a = { cidr_block = "10.0.1.128/25", availability_zone = "us-east-1a" }
    }
  }
}
