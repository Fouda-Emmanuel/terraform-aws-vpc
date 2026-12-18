provider "aws" {
  region = var.aws_region
}

module "vpc" {
  source = "../.."

  name               = var.name
  vpc_cidr           = "10.0.0.0/16"
  availability_zones = ["us-east-1a", "us-east-1b"]
  nat_gateway_mode   = "single"

  public_subnets = {
    "public-1a" = {
      cidr_block        = "10.0.0.0/24"
      availability_zone = "us-east-1a"
    }
    "public-1b" = {
      cidr_block        = "10.0.1.0/24"
      availability_zone = "us-east-1b"
    }
  }

  private_subnets = {
    "private-1a" = {
      cidr_block        = "10.0.10.0/24"
      availability_zone = "us-east-1a"
    }
    "private-1b" = {
      cidr_block        = "10.0.11.0/24"
      availability_zone = "us-east-1b"
    }
  }

  tags = {
    Example = "basic"
  }
}
