# terraform-aws-vpc

Production-grade, reusable Terraform module for provisioning an AWS VPC with explicit tiered subnets, routing, optional NAT Gateways, and a locked-down default security group.

## Features

- **Explicit CIDR management**: Requires explicit, canonical IPv4 CIDRs (`/16`–`/28`) and validates VPC containment and pairwise non-overlap within and across all subnet tiers using pure HCL.
- **Stable `for_each` resource addressing**: All subnets, route tables, route associations, EIPs, and NAT Gateways use meaningful string keys rather than `count`-based indexing.
- **Tiered subnet isolation**:
  - `public_subnets`: Associated with a shared public route table (`0.0.0.0/0` -> Internet Gateway). `map_public_ip_on_launch` defaults to `false`.
  - `private_subnets`: Associated with per-AZ private route tables (`0.0.0.0/0` -> NAT Gateway when enabled), enabling mode transitions without replacing route tables.
  - `database_subnets`: Associated with an isolated database route table with **no default internet route**.
- **Flexible NAT Gateway topology**:
  - `none` (default): Zero NAT Gateways or EIPs created.
  - `single`: One shared NAT Gateway in a chosen (or first sorted) public subnet.
  - `per_az`: One NAT Gateway per configured Availability Zone (enforces one public and one private subnet per configured AZ).
  - Supports both module-managed EIPs and caller-provided `nat_eip_allocation_ids` (including mixed partial overrides).
- **Security by default**: Adopts and locks down `aws_default_security_group` with zero ingress or egress rules by default, and omits the Internet Gateway when `public_subnets` is empty.

## Usage

```hcl
module "vpc" {
  source = "git::https://github.com/Fouda-Emmanuel/terraform-aws-vpc.git?ref=v1.0.0"

  name               = "app-prod"
  vpc_cidr           = "10.0.0.0/16"
  availability_zones = ["us-east-1a", "us-east-1b"]
  nat_gateway_mode   = "per_az"

  public_subnets = {
    "public-1a" = { cidr_block = "10.0.0.0/24", availability_zone = "us-east-1a" }
    "public-1b" = { cidr_block = "10.0.1.0/24", availability_zone = "us-east-1b" }
  }

  private_subnets = {
    "private-1a" = { cidr_block = "10.0.16.0/20", availability_zone = "us-east-1a" }
    "private-1b" = { cidr_block = "10.0.32.0/20", availability_zone = "us-east-1b" }
  }

  database_subnets = {
    "db-1a" = { cidr_block = "10.0.64.0/24", availability_zone = "us-east-1a" }
    "db-1b" = { cidr_block = "10.0.65.0/24", availability_zone = "us-east-1b" }
  }

  tags = {
    Environment = "production"
    ManagedBy   = "terraform"
  }
}
```

## Examples

- [Basic VPC](examples/basic): Two-AZ public + private VPC with `single` NAT Gateway.
- [Complete VPC](examples/complete): Three-AZ public + private + database VPC with `per_az` NAT Gateways, locked-down default SG, and tier tags.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 5.0, < 7.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 5.0, < 7.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [aws_default_security_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/default_security_group) | resource |
| [aws_eip.nat](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eip) | resource |
| [aws_internet_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway) | resource |
| [aws_nat_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/nat_gateway) | resource |
| [aws_route.private_nat](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |
| [aws_route.public_internet](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |
| [aws_route_table.database](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table.public](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table_association.database](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_route_table_association.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_route_table_association.public](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_subnet.database](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_subnet.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_subnet.public](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_vpc.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_availability_zones"></a> [availability\_zones](#input\_availability\_zones) | Optional list of allowed Availability Zones. When non-empty, all subnet availability\_zone values must belong to this list, and per\_az NAT mode requires one public and one private subnet in each AZ. | `list(string)` | `[]` | no |
| <a name="input_database_subnet_tags"></a> [database\_subnet\_tags](#input\_database\_subnet\_tags) | Additional tags merged onto all database subnets (before per-subnet tags). | `map(string)` | `{}` | no |
| <a name="input_database_subnets"></a> [database\_subnets](#input\_database\_subnets) | Map of database/isolated subnets keyed by stable logical name. Route tables have no default internet route. | <pre>map(object({<br/>    cidr_block        = string<br/>    availability_zone = string<br/>    tags              = optional(map(string), {})<br/>  }))</pre> | `{}` | no |
| <a name="input_enable_dns_hostnames"></a> [enable\_dns\_hostnames](#input\_enable\_dns\_hostnames) | Whether to enable DNS hostnames in the VPC. Requires enable\_dns\_support = true. | `bool` | `true` | no |
| <a name="input_enable_dns_support"></a> [enable\_dns\_support](#input\_enable\_dns\_support) | Whether to enable DNS resolution in the VPC. | `bool` | `true` | no |
| <a name="input_instance_tenancy"></a> [instance\_tenancy](#input\_instance\_tenancy) | Tenancy option for instances launched into the VPC ('default' or 'dedicated'). | `string` | `"default"` | no |
| <a name="input_manage_default_security_group"></a> [manage\_default\_security\_group](#input\_manage\_default\_security\_group) | Whether to adopt and lock down the VPC default security group with zero ingress or egress rules. | `bool` | `true` | no |
| <a name="input_name"></a> [name](#input\_name) | Base name prefix applied to the VPC and related networking resources. | `string` | n/a | yes |
| <a name="input_nat_eip_allocation_ids"></a> [nat\_eip\_allocation\_ids](#input\_nat\_eip\_allocation\_ids) | Optional map of existing EIP allocation IDs (eipalloc-...). Keys must be 'single' for single mode, or AZ names for per\_az mode. Missing keys receive module-managed EIPs. | `map(string)` | `{}` | no |
| <a name="input_nat_gateway_mode"></a> [nat\_gateway\_mode](#input\_nat\_gateway\_mode) | NAT Gateway topology for private subnets: 'none' (no NAT), 'single' (one shared NAT), or 'per\_az' (one NAT per configured AZ). | `string` | `"none"` | no |
| <a name="input_private_subnet_tags"></a> [private\_subnet\_tags](#input\_private\_subnet\_tags) | Additional tags merged onto all private subnets (before per-subnet tags). | `map(string)` | `{}` | no |
| <a name="input_private_subnets"></a> [private\_subnets](#input\_private\_subnets) | Map of private subnets keyed by stable logical name. Explicit IPv4 CIDRs and Availability Zones are required. | <pre>map(object({<br/>    cidr_block        = string<br/>    availability_zone = string<br/>    tags              = optional(map(string), {})<br/>  }))</pre> | `{}` | no |
| <a name="input_public_subnet_tags"></a> [public\_subnet\_tags](#input\_public\_subnet\_tags) | Additional tags merged onto all public subnets (before per-subnet tags). | `map(string)` | `{}` | no |
| <a name="input_public_subnets"></a> [public\_subnets](#input\_public\_subnets) | Map of public subnets keyed by stable logical name. Explicit IPv4 CIDRs and Availability Zones are required. | <pre>map(object({<br/>    cidr_block              = string<br/>    availability_zone       = string<br/>    map_public_ip_on_launch = optional(bool, false)<br/>    tags                    = optional(map(string), {})<br/>  }))</pre> | `{}` | no |
| <a name="input_single_nat_gateway_subnet_key"></a> [single\_nat\_gateway\_subnet\_key](#input\_single\_nat\_gateway\_subnet\_key) | Key in var.public\_subnets where the single NAT Gateway is placed when nat\_gateway\_mode = 'single'. Defaults to the lexicographically first public subnet key. | `string` | `null` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Common tags applied to all taggable resources created by this module. | `map(string)` | `{}` | no |
| <a name="input_vpc_cidr"></a> [vpc\_cidr](#input\_vpc\_cidr) | Primary IPv4 CIDR block for the VPC (canonical IPv4 CIDR between /16 and /28). | `string` | n/a | yes |
| <a name="input_vpc_tags"></a> [vpc\_tags](#input\_vpc\_tags) | Additional tags merged onto the VPC resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_configured_availability_zones"></a> [configured\_availability\_zones](#output\_configured\_availability\_zones) | Sorted list of effective Availability Zones configured for the VPC. |
| <a name="output_database_route_table_id"></a> [database\_route\_table\_id](#output\_database\_route\_table\_id) | ID of the database route table, or null when no database subnets are configured. |
| <a name="output_database_subnet_cidrs"></a> [database\_subnet\_cidrs](#output\_database\_subnet\_cidrs) | List of database subnet CIDR blocks sorted deterministically by input key. |
| <a name="output_database_subnet_ids"></a> [database\_subnet\_ids](#output\_database\_subnet\_ids) | List of database subnet IDs sorted deterministically by input key. |
| <a name="output_database_subnets"></a> [database\_subnets](#output\_database\_subnets) | Map of database subnet attributes keyed by input key. |
| <a name="output_default_security_group_id"></a> [default\_security\_group\_id](#output\_default\_security\_group\_id) | ID of the managed default security group, or null when manage\_default\_security\_group = false. |
| <a name="output_internet_gateway_arn"></a> [internet\_gateway\_arn](#output\_internet\_gateway\_arn) | ARN of the Internet Gateway, or null when no public subnets are configured. |
| <a name="output_internet_gateway_id"></a> [internet\_gateway\_id](#output\_internet\_gateway\_id) | ID of the Internet Gateway, or null when no public subnets are configured. |
| <a name="output_nat_eip_allocation_ids"></a> [nat\_eip\_allocation\_ids](#output\_nat\_eip\_allocation\_ids) | Map of NAT Gateway key ('single' or Availability Zone) to resolved Elastic IP allocation ID. |
| <a name="output_nat_gateway_ids"></a> [nat\_gateway\_ids](#output\_nat\_gateway\_ids) | Map of NAT Gateway key ('single' or Availability Zone) to NAT Gateway ID. |
| <a name="output_nat_gateway_public_ips"></a> [nat\_gateway\_public\_ips](#output\_nat\_gateway\_public\_ips) | Map of NAT Gateway key ('single' or Availability Zone) to NAT Gateway public IP address. |
| <a name="output_private_route_table_ids"></a> [private\_route\_table\_ids](#output\_private\_route\_table\_ids) | Map of Availability Zone to private route table ID. |
| <a name="output_private_subnet_cidrs"></a> [private\_subnet\_cidrs](#output\_private\_subnet\_cidrs) | List of private subnet CIDR blocks sorted deterministically by input key. |
| <a name="output_private_subnet_ids"></a> [private\_subnet\_ids](#output\_private\_subnet\_ids) | List of private subnet IDs sorted deterministically by input key. |
| <a name="output_private_subnets"></a> [private\_subnets](#output\_private\_subnets) | Map of private subnet attributes keyed by input key. |
| <a name="output_public_route_table_id"></a> [public\_route\_table\_id](#output\_public\_route\_table\_id) | ID of the public route table, or null when no public subnets are configured. |
| <a name="output_public_subnet_cidrs"></a> [public\_subnet\_cidrs](#output\_public\_subnet\_cidrs) | List of public subnet CIDR blocks sorted deterministically by input key. |
| <a name="output_public_subnet_ids"></a> [public\_subnet\_ids](#output\_public\_subnet\_ids) | List of public subnet IDs sorted deterministically by input key. |
| <a name="output_public_subnets"></a> [public\_subnets](#output\_public\_subnets) | Map of public subnet attributes keyed by input key. |
| <a name="output_vpc_arn"></a> [vpc\_arn](#output\_vpc\_arn) | ARN of the VPC. |
| <a name="output_vpc_cidr_block"></a> [vpc\_cidr\_block](#output\_vpc\_cidr\_block) | Primary IPv4 CIDR block of the VPC. |
| <a name="output_vpc_id"></a> [vpc\_id](#output\_vpc\_id) | ID of the VPC. |
<!-- END_TF_DOCS -->
