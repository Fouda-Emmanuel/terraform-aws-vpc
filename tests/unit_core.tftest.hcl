mock_provider "aws" {}

run "defaults_and_isolated_vpc_without_public_subnets" {
  variables {
    name     = "isolated-vpc"
    vpc_cidr = "10.20.0.0/16"
    database_subnets = {
      db-1a = {
        cidr_block        = "10.20.1.0/24"
        availability_zone = "us-east-1a"
      }
      db-1b = {
        cidr_block        = "10.20.2.0/24"
        availability_zone = "us-east-1b"
      }
    }
    tags = {
      Environment = "test"
    }
  }

  assert {
    condition     = aws_vpc.this.cidr_block == "10.20.0.0/16"
    error_message = "VPC CIDR block mismatch."
  }

  assert {
    condition     = aws_vpc.this.enable_dns_support == true && aws_vpc.this.enable_dns_hostnames == true
    error_message = "DNS support and hostnames should default to true."
  }

  assert {
    condition     = aws_vpc.this.instance_tenancy == "default"
    error_message = "instance_tenancy should default to default."
  }

  assert {
    condition     = length(aws_default_security_group.this) == 1
    error_message = "Default security group should be managed and locked down by default."
  }

  assert {
    condition     = length(aws_default_security_group.this["default"].ingress) == 0 && length(aws_default_security_group.this["default"].egress) == 0
    error_message = "Managed default security group must have zero ingress and egress rules."
  }

  assert {
    condition     = length(aws_internet_gateway.this) == 0 && output.internet_gateway_id == null
    error_message = "Internet Gateway must not be created when public_subnets is empty."
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 0 && length(aws_eip.nat) == 0
    error_message = "No NAT Gateways or EIPs should be created by default (nat_gateway_mode = none)."
  }

  assert {
    condition     = length(output.database_subnet_ids) == 2 && output.database_route_table_id != null
    error_message = "Database subnets and route table outputs should be populated."
  }

  assert {
    condition     = output.configured_availability_zones == tolist(["us-east-1a", "us-east-1b"])
    error_message = "Configured AZs should be derived and sorted from subnets."
  }
}

run "unmanaged_default_sg_and_tag_precedence" {
  variables {
    name                          = "custom-vpc"
    vpc_cidr                      = "10.30.0.0/16"
    manage_default_security_group = false
    public_subnets = {
      b-pub = {
        cidr_block              = "10.30.2.0/24"
        availability_zone       = "us-east-1b"
        map_public_ip_on_launch = true
        tags = {
          Custom = "subnet-level"
        }
      }
      a-pub = {
        cidr_block        = "10.30.1.0/24"
        availability_zone = "us-east-1a"
      }
    }
    tags = {
      Owner  = "platform"
      Custom = "global-level"
    }
    vpc_tags = {
      Role = "core-network"
    }
    public_subnet_tags = {
      "kubernetes.io/role/elb" = "1"
      Custom                   = "tier-level"
    }
  }

  assert {
    condition     = length(aws_default_security_group.this) == 0 && output.default_security_group_id == null
    error_message = "Default security group should not be managed when manage_default_security_group = false."
  }

  assert {
    condition     = length(aws_internet_gateway.this) == 1 && output.internet_gateway_id != null
    error_message = "Internet Gateway should be created when public_subnets is non-empty."
  }

  assert {
    condition     = aws_subnet.public["a-pub"].map_public_ip_on_launch == false
    error_message = "Public subnet map_public_ip_on_launch should default to false."
  }

  assert {
    condition     = aws_subnet.public["b-pub"].map_public_ip_on_launch == true
    error_message = "Public subnet map_public_ip_on_launch override should be respected."
  }

  assert {
    condition     = aws_vpc.this.tags["Role"] == "core-network" && aws_vpc.this.tags["Owner"] == "platform"
    error_message = "VPC tags should merge common tags and vpc_tags."
  }

  assert {
    condition     = aws_subnet.public["b-pub"].tags["Custom"] == "subnet-level" && aws_subnet.public["b-pub"].tags["kubernetes.io/role/elb"] == "1"
    error_message = "Per-subnet tags must override tier tags and global tags."
  }

  assert {
    condition     = output.public_subnet_cidrs == ["10.30.1.0/24", "10.30.2.0/24"]
    error_message = "List outputs must be deterministically sorted by input key."
  }
}
