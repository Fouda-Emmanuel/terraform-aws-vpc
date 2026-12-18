provider "aws" {
  region = var.aws_region
}

module "vpc" {
  source = "../.."

  name                          = var.name
  vpc_cidr                      = "10.10.0.0/16"
  availability_zones            = ["us-east-1a", "us-east-1b", "us-east-1c"]
  nat_gateway_mode              = "per_az"
  nat_eip_allocation_ids        = var.nat_eip_allocation_ids
  enable_dns_support            = true
  enable_dns_hostnames          = true
  manage_default_security_group = true

  public_subnets = {
    "public-1a" = {
      cidr_block        = "10.10.0.0/24"
      availability_zone = "us-east-1a"
    }
    "public-1b" = {
      cidr_block        = "10.10.1.0/24"
      availability_zone = "us-east-1b"
    }
    "public-1c" = {
      cidr_block        = "10.10.2.0/24"
      availability_zone = "us-east-1c"
    }
  }

  private_subnets = {
    "private-1a" = {
      cidr_block        = "10.10.16.0/20"
      availability_zone = "us-east-1a"
    }
    "private-1b" = {
      cidr_block        = "10.10.32.0/20"
      availability_zone = "us-east-1b"
    }
    "private-1c" = {
      cidr_block        = "10.10.48.0/20"
      availability_zone = "us-east-1c"
    }
  }

  database_subnets = {
    "db-1a" = {
      cidr_block        = "10.10.64.0/24"
      availability_zone = "us-east-1a"
    }
    "db-1b" = {
      cidr_block        = "10.10.65.0/24"
      availability_zone = "us-east-1b"
    }
    "db-1c" = {
      cidr_block        = "10.10.66.0/24"
      availability_zone = "us-east-1c"
    }
  }

  vpc_tags = {
    NetworkTier = "core"
  }

  public_subnet_tags = {
    Access = "public"
  }

  private_subnet_tags = {
    Access = "private"
  }

  database_subnet_tags = {
    Access = "isolated"
  }

  tags = {
    Example     = "complete"
    Environment = "production"
  }
}
