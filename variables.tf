variable "name" {
  type        = string
  description = "Base name prefix applied to the VPC and related networking resources."
  nullable    = false

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "name must be a non-empty string."
  }
}

variable "vpc_cidr" {
  type        = string
  description = "Primary IPv4 CIDR block for the VPC (canonical IPv4 CIDR between /16 and /28)."
  nullable    = false

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr)) && try(cidrsubnet(var.vpc_cidr, 0, 0) == var.vpc_cidr, false)
    error_message = "vpc_cidr must be a canonical IPv4 CIDR block (no host bits set, e.g. 10.0.0.0/16)."
  }

  validation {
    condition = (
      !(can(cidrnetmask(var.vpc_cidr)) && try(cidrsubnet(var.vpc_cidr, 0, 0) == var.vpc_cidr, false)) ||
      try(tonumber(split("/", var.vpc_cidr)[1]) >= 16 && tonumber(split("/", var.vpc_cidr)[1]) <= 28, false)
    )
    error_message = "vpc_cidr prefix length must be between /16 and /28."
  }
}

variable "availability_zones" {
  type        = list(string)
  description = "Optional list of allowed Availability Zones. When non-empty, all subnet availability_zone values must belong to this list, and per_az NAT mode requires one public and one private subnet in each AZ."
  default     = []
  nullable    = false

  validation {
    condition     = alltrue([for az in var.availability_zones : length(trimspace(az)) > 0])
    error_message = "availability_zones must not contain empty or whitespace-only values."
  }

  validation {
    condition     = length(var.availability_zones) == length(distinct(var.availability_zones))
    error_message = "availability_zones must not contain duplicate values."
  }
}

variable "public_subnets" {
  type = map(object({
    cidr_block              = string
    availability_zone       = string
    map_public_ip_on_launch = optional(bool, false)
    tags                    = optional(map(string), {})
  }))
  description = "Map of public subnets keyed by stable logical name. Explicit IPv4 CIDRs and Availability Zones are required."
  default     = {}
  nullable    = false

  validation {
    condition = alltrue([
      for k, s in var.public_subnets :
      can(cidrnetmask(s.cidr_block)) && try(cidrsubnet(s.cidr_block, 0, 0) == s.cidr_block, false)
    ])
    error_message = "All public_subnets cidr_block values must be canonical IPv4 CIDR blocks."
  }

  validation {
    condition = alltrue([
      for k, s in var.public_subnets : (
        !(can(cidrnetmask(s.cidr_block)) && try(cidrsubnet(s.cidr_block, 0, 0) == s.cidr_block, false)) ||
        try(tonumber(split("/", s.cidr_block)[1]) >= 16 && tonumber(split("/", s.cidr_block)[1]) <= 28, false)
      )
    ])
    error_message = "All public_subnets cidr_block prefix lengths must be between /16 and /28."
  }

  validation {
    condition = (
      !(can(cidrnetmask(var.vpc_cidr)) && try(cidrsubnet(var.vpc_cidr, 0, 0) == var.vpc_cidr, false)) ||
      alltrue([
        for k, s in var.public_subnets : (
          !(can(cidrnetmask(s.cidr_block)) && try(cidrsubnet(s.cidr_block, 0, 0) == s.cidr_block, false)) ||
          try(
            tonumber(split("/", s.cidr_block)[1]) >= tonumber(split("/", var.vpc_cidr)[1]) &&
            cidrsubnet("${cidrhost(s.cidr_block, 0)}/${split("/", var.vpc_cidr)[1]}", 0, 0) == var.vpc_cidr,
            false
          )
        )
      ])
    )
    error_message = "Every public_subnets cidr_block must be contained within vpc_cidr."
  }

  validation {
    condition = alltrue([
      for pair in setproduct(range(length(var.public_subnets)), range(length(var.public_subnets))) : (
        pair[0] >= pair[1] ||
        !(can(cidrnetmask(values(var.public_subnets)[pair[0]].cidr_block)) && try(cidrsubnet(values(var.public_subnets)[pair[0]].cidr_block, 0, 0) == values(var.public_subnets)[pair[0]].cidr_block, false)) ||
        !(can(cidrnetmask(values(var.public_subnets)[pair[1]].cidr_block)) && try(cidrsubnet(values(var.public_subnets)[pair[1]].cidr_block, 0, 0) == values(var.public_subnets)[pair[1]].cidr_block, false)) ||
        !try(
          (
            tonumber(split("/", values(var.public_subnets)[pair[0]].cidr_block)[1]) <= tonumber(split("/", values(var.public_subnets)[pair[1]].cidr_block)[1]) &&
            cidrsubnet("${cidrhost(values(var.public_subnets)[pair[1]].cidr_block, 0)}/${split("/", values(var.public_subnets)[pair[0]].cidr_block)[1]}", 0, 0) == values(var.public_subnets)[pair[0]].cidr_block
            ) || (
            tonumber(split("/", values(var.public_subnets)[pair[1]].cidr_block)[1]) <= tonumber(split("/", values(var.public_subnets)[pair[0]].cidr_block)[1]) &&
            cidrsubnet("${cidrhost(values(var.public_subnets)[pair[0]].cidr_block, 0)}/${split("/", values(var.public_subnets)[pair[1]].cidr_block)[1]}", 0, 0) == values(var.public_subnets)[pair[1]].cidr_block
          ),
          false
        )
      )
    ])
    error_message = "public_subnets CIDR blocks must not overlap."
  }

  validation {
    condition     = alltrue([for k, s in var.public_subnets : length(trimspace(s.availability_zone)) > 0])
    error_message = "All public_subnets availability_zone values must be non-empty."
  }

  validation {
    condition = (
      length(var.availability_zones) == 0 ||
      alltrue([for k, s in var.public_subnets : contains(var.availability_zones, s.availability_zone)])
    )
    error_message = "All public_subnets availability_zone values must be present in var.availability_zones."
  }
}

variable "private_subnets" {
  type = map(object({
    cidr_block        = string
    availability_zone = string
    tags              = optional(map(string), {})
  }))
  description = "Map of private subnets keyed by stable logical name. Explicit IPv4 CIDRs and Availability Zones are required."
  default     = {}
  nullable    = false

  validation {
    condition = alltrue([
      for k, s in var.private_subnets :
      can(cidrnetmask(s.cidr_block)) && try(cidrsubnet(s.cidr_block, 0, 0) == s.cidr_block, false)
    ])
    error_message = "All private_subnets cidr_block values must be canonical IPv4 CIDR blocks."
  }

  validation {
    condition = alltrue([
      for k, s in var.private_subnets : (
        !(can(cidrnetmask(s.cidr_block)) && try(cidrsubnet(s.cidr_block, 0, 0) == s.cidr_block, false)) ||
        try(tonumber(split("/", s.cidr_block)[1]) >= 16 && tonumber(split("/", s.cidr_block)[1]) <= 28, false)
      )
    ])
    error_message = "All private_subnets cidr_block prefix lengths must be between /16 and /28."
  }

  validation {
    condition = (
      !(can(cidrnetmask(var.vpc_cidr)) && try(cidrsubnet(var.vpc_cidr, 0, 0) == var.vpc_cidr, false)) ||
      alltrue([
        for k, s in var.private_subnets : (
          !(can(cidrnetmask(s.cidr_block)) && try(cidrsubnet(s.cidr_block, 0, 0) == s.cidr_block, false)) ||
          try(
            tonumber(split("/", s.cidr_block)[1]) >= tonumber(split("/", var.vpc_cidr)[1]) &&
            cidrsubnet("${cidrhost(s.cidr_block, 0)}/${split("/", var.vpc_cidr)[1]}", 0, 0) == var.vpc_cidr,
            false
          )
        )
      ])
    )
    error_message = "Every private_subnets cidr_block must be contained within vpc_cidr."
  }

  validation {
    condition = alltrue([
      for pair in setproduct(range(length(var.private_subnets)), range(length(var.private_subnets))) : (
        pair[0] >= pair[1] ||
        !(can(cidrnetmask(values(var.private_subnets)[pair[0]].cidr_block)) && try(cidrsubnet(values(var.private_subnets)[pair[0]].cidr_block, 0, 0) == values(var.private_subnets)[pair[0]].cidr_block, false)) ||
        !(can(cidrnetmask(values(var.private_subnets)[pair[1]].cidr_block)) && try(cidrsubnet(values(var.private_subnets)[pair[1]].cidr_block, 0, 0) == values(var.private_subnets)[pair[1]].cidr_block, false)) ||
        !try(
          (
            tonumber(split("/", values(var.private_subnets)[pair[0]].cidr_block)[1]) <= tonumber(split("/", values(var.private_subnets)[pair[1]].cidr_block)[1]) &&
            cidrsubnet("${cidrhost(values(var.private_subnets)[pair[1]].cidr_block, 0)}/${split("/", values(var.private_subnets)[pair[0]].cidr_block)[1]}", 0, 0) == values(var.private_subnets)[pair[0]].cidr_block
            ) || (
            tonumber(split("/", values(var.private_subnets)[pair[1]].cidr_block)[1]) <= tonumber(split("/", values(var.private_subnets)[pair[0]].cidr_block)[1]) &&
            cidrsubnet("${cidrhost(values(var.private_subnets)[pair[0]].cidr_block, 0)}/${split("/", values(var.private_subnets)[pair[1]].cidr_block)[1]}", 0, 0) == values(var.private_subnets)[pair[1]].cidr_block
          ),
          false
        )
      )
    ])
    error_message = "private_subnets CIDR blocks must not overlap."
  }

  validation {
    condition = alltrue([
      for pair in setproduct(
        [for s in values(var.private_subnets) : s.cidr_block],
        [for s in values(var.public_subnets) : s.cidr_block]
        ) : (
        !(can(cidrnetmask(pair[0])) && try(cidrsubnet(pair[0], 0, 0) == pair[0], false)) ||
        !(can(cidrnetmask(pair[1])) && try(cidrsubnet(pair[1], 0, 0) == pair[1], false)) ||
        !try(
          (
            tonumber(split("/", pair[0])[1]) <= tonumber(split("/", pair[1])[1]) &&
            cidrsubnet("${cidrhost(pair[1], 0)}/${split("/", pair[0])[1]}", 0, 0) == pair[0]
            ) || (
            tonumber(split("/", pair[1])[1]) <= tonumber(split("/", pair[0])[1]) &&
            cidrsubnet("${cidrhost(pair[0], 0)}/${split("/", pair[1])[1]}", 0, 0) == pair[1]
          ),
          false
        )
      )
    ])
    error_message = "private_subnets CIDR blocks must not overlap with public_subnets."
  }

  validation {
    condition     = alltrue([for k, s in var.private_subnets : length(trimspace(s.availability_zone)) > 0])
    error_message = "All private_subnets availability_zone values must be non-empty."
  }

  validation {
    condition = (
      length(var.availability_zones) == 0 ||
      alltrue([for k, s in var.private_subnets : contains(var.availability_zones, s.availability_zone)])
    )
    error_message = "All private_subnets availability_zone values must be present in var.availability_zones."
  }
}

variable "database_subnets" {
  type = map(object({
    cidr_block        = string
    availability_zone = string
    tags              = optional(map(string), {})
  }))
  description = "Map of database/isolated subnets keyed by stable logical name. Route tables have no default internet route."
  default     = {}
  nullable    = false

  validation {
    condition = alltrue([
      for k, s in var.database_subnets :
      can(cidrnetmask(s.cidr_block)) && try(cidrsubnet(s.cidr_block, 0, 0) == s.cidr_block, false)
    ])
    error_message = "All database_subnets cidr_block values must be canonical IPv4 CIDR blocks."
  }

  validation {
    condition = alltrue([
      for k, s in var.database_subnets : (
        !(can(cidrnetmask(s.cidr_block)) && try(cidrsubnet(s.cidr_block, 0, 0) == s.cidr_block, false)) ||
        try(tonumber(split("/", s.cidr_block)[1]) >= 16 && tonumber(split("/", s.cidr_block)[1]) <= 28, false)
      )
    ])
    error_message = "All database_subnets cidr_block prefix lengths must be between /16 and /28."
  }

  validation {
    condition = (
      !(can(cidrnetmask(var.vpc_cidr)) && try(cidrsubnet(var.vpc_cidr, 0, 0) == var.vpc_cidr, false)) ||
      alltrue([
        for k, s in var.database_subnets : (
          !(can(cidrnetmask(s.cidr_block)) && try(cidrsubnet(s.cidr_block, 0, 0) == s.cidr_block, false)) ||
          try(
            tonumber(split("/", s.cidr_block)[1]) >= tonumber(split("/", var.vpc_cidr)[1]) &&
            cidrsubnet("${cidrhost(s.cidr_block, 0)}/${split("/", var.vpc_cidr)[1]}", 0, 0) == var.vpc_cidr,
            false
          )
        )
      ])
    )
    error_message = "Every database_subnets cidr_block must be contained within vpc_cidr."
  }

  validation {
    condition = alltrue([
      for pair in setproduct(range(length(var.database_subnets)), range(length(var.database_subnets))) : (
        pair[0] >= pair[1] ||
        !(can(cidrnetmask(values(var.database_subnets)[pair[0]].cidr_block)) && try(cidrsubnet(values(var.database_subnets)[pair[0]].cidr_block, 0, 0) == values(var.database_subnets)[pair[0]].cidr_block, false)) ||
        !(can(cidrnetmask(values(var.database_subnets)[pair[1]].cidr_block)) && try(cidrsubnet(values(var.database_subnets)[pair[1]].cidr_block, 0, 0) == values(var.database_subnets)[pair[1]].cidr_block, false)) ||
        !try(
          (
            tonumber(split("/", values(var.database_subnets)[pair[0]].cidr_block)[1]) <= tonumber(split("/", values(var.database_subnets)[pair[1]].cidr_block)[1]) &&
            cidrsubnet("${cidrhost(values(var.database_subnets)[pair[1]].cidr_block, 0)}/${split("/", values(var.database_subnets)[pair[0]].cidr_block)[1]}", 0, 0) == values(var.database_subnets)[pair[0]].cidr_block
            ) || (
            tonumber(split("/", values(var.database_subnets)[pair[1]].cidr_block)[1]) <= tonumber(split("/", values(var.database_subnets)[pair[0]].cidr_block)[1]) &&
            cidrsubnet("${cidrhost(values(var.database_subnets)[pair[0]].cidr_block, 0)}/${split("/", values(var.database_subnets)[pair[1]].cidr_block)[1]}", 0, 0) == values(var.database_subnets)[pair[1]].cidr_block
          ),
          false
        )
      )
    ])
    error_message = "database_subnets CIDR blocks must not overlap."
  }

  validation {
    condition = alltrue([
      for pair in setproduct(
        [for s in values(var.database_subnets) : s.cidr_block],
        concat(
          [for s in values(var.public_subnets) : s.cidr_block],
          [for s in values(var.private_subnets) : s.cidr_block]
        )
        ) : (
        !(can(cidrnetmask(pair[0])) && try(cidrsubnet(pair[0], 0, 0) == pair[0], false)) ||
        !(can(cidrnetmask(pair[1])) && try(cidrsubnet(pair[1], 0, 0) == pair[1], false)) ||
        !try(
          (
            tonumber(split("/", pair[0])[1]) <= tonumber(split("/", pair[1])[1]) &&
            cidrsubnet("${cidrhost(pair[1], 0)}/${split("/", pair[0])[1]}", 0, 0) == pair[0]
            ) || (
            tonumber(split("/", pair[1])[1]) <= tonumber(split("/", pair[0])[1]) &&
            cidrsubnet("${cidrhost(pair[0], 0)}/${split("/", pair[1])[1]}", 0, 0) == pair[1]
          ),
          false
        )
      )
    ])
    error_message = "database_subnets CIDR blocks must not overlap with public_subnets or private_subnets."
  }

  validation {
    condition     = alltrue([for k, s in var.database_subnets : length(trimspace(s.availability_zone)) > 0])
    error_message = "All database_subnets availability_zone values must be non-empty."
  }

  validation {
    condition = (
      length(var.availability_zones) == 0 ||
      alltrue([for k, s in var.database_subnets : contains(var.availability_zones, s.availability_zone)])
    )
    error_message = "All database_subnets availability_zone values must be present in var.availability_zones."
  }
}

variable "nat_gateway_mode" {
  type        = string
  description = "NAT Gateway topology for private subnets: 'none' (no NAT), 'single' (one shared NAT), or 'per_az' (one NAT per configured AZ)."
  default     = "none"
  nullable    = false

  validation {
    condition     = contains(["none", "single", "per_az"], var.nat_gateway_mode)
    error_message = "nat_gateway_mode must be one of: none, single, per_az."
  }

  validation {
    condition = (
      var.nat_gateway_mode != "single" ||
      (length(var.public_subnets) >= 1 && length(var.private_subnets) >= 1)
    )
    error_message = "nat_gateway_mode = \"single\" requires at least one public subnet and at least one private subnet."
  }

  validation {
    condition = (
      var.nat_gateway_mode != "per_az" ||
      (
        length(
          toset(
            length(var.availability_zones) > 0 ? var.availability_zones : concat(
              [for s in var.public_subnets : s.availability_zone],
              [for s in var.private_subnets : s.availability_zone],
              [for s in var.database_subnets : s.availability_zone]
            )
          )
        ) >= 1 &&
        alltrue([
          for az in toset(
            length(var.availability_zones) > 0 ? var.availability_zones : concat(
              [for s in var.public_subnets : s.availability_zone],
              [for s in var.private_subnets : s.availability_zone],
              [for s in var.database_subnets : s.availability_zone]
            )
            ) : (
            length([for k, s in var.public_subnets : k if s.availability_zone == az]) == 1 &&
            length([for k, s in var.private_subnets : k if s.availability_zone == az]) == 1
          )
        ])
      )
    )
    error_message = "nat_gateway_mode = \"per_az\" requires at least one configured AZ and exactly one public subnet and one private subnet in every configured AZ."
  }
}

variable "single_nat_gateway_subnet_key" {
  type        = string
  description = "Key in var.public_subnets where the single NAT Gateway is placed when nat_gateway_mode = 'single'. Defaults to the lexicographically first public subnet key."
  default     = null
  nullable    = true

  validation {
    condition     = var.nat_gateway_mode == "single" || var.single_nat_gateway_subnet_key == null
    error_message = "single_nat_gateway_subnet_key may only be set when nat_gateway_mode = \"single\"."
  }

  validation {
    condition = (
      var.single_nat_gateway_subnet_key == null || var.nat_gateway_mode != "single"
      ? true
      : contains(keys(var.public_subnets), var.single_nat_gateway_subnet_key)
    )
    error_message = "single_nat_gateway_subnet_key must match a key in var.public_subnets."
  }
}

variable "nat_eip_allocation_ids" {
  type        = map(string)
  description = "Optional map of existing EIP allocation IDs (eipalloc-...). Keys must be 'single' for single mode, or AZ names for per_az mode. Missing keys receive module-managed EIPs."
  default     = {}
  nullable    = false

  validation {
    condition     = var.nat_gateway_mode != "none" || length(var.nat_eip_allocation_ids) == 0
    error_message = "nat_eip_allocation_ids must be empty when nat_gateway_mode = \"none\"."
  }

  validation {
    condition = (
      var.nat_gateway_mode != "single" ||
      alltrue([for k in keys(var.nat_eip_allocation_ids) : k == "single"])
    )
    error_message = "When nat_gateway_mode = \"single\", nat_eip_allocation_ids only accepts the key \"single\"."
  }

  validation {
    condition = (
      var.nat_gateway_mode != "per_az" ||
      alltrue([
        for k in keys(var.nat_eip_allocation_ids) : contains(
          toset(
            length(var.availability_zones) > 0 ? var.availability_zones : concat(
              [for s in var.public_subnets : s.availability_zone],
              [for s in var.private_subnets : s.availability_zone],
              [for s in var.database_subnets : s.availability_zone]
            )
          ),
          k
        )
      ])
    )
    error_message = "When nat_gateway_mode = \"per_az\", all nat_eip_allocation_ids keys must be configured Availability Zones."
  }

  validation {
    condition     = alltrue([for k, id in var.nat_eip_allocation_ids : can(regex("^eipalloc-[0-9a-f]{8,17}$", id))])
    error_message = "All nat_eip_allocation_ids values must be valid AWS EIP allocation IDs (eipalloc-...)."
  }
}

variable "enable_dns_support" {
  type        = bool
  description = "Whether to enable DNS resolution in the VPC."
  default     = true
  nullable    = false
}

variable "enable_dns_hostnames" {
  type        = bool
  description = "Whether to enable DNS hostnames in the VPC. Requires enable_dns_support = true."
  default     = true
  nullable    = false

  validation {
    condition     = !(var.enable_dns_hostnames && !var.enable_dns_support)
    error_message = "enable_dns_hostnames = true requires enable_dns_support = true."
  }
}

variable "instance_tenancy" {
  type        = string
  description = "Tenancy option for instances launched into the VPC ('default' or 'dedicated')."
  default     = "default"
  nullable    = false

  validation {
    condition     = contains(["default", "dedicated"], var.instance_tenancy)
    error_message = "instance_tenancy must be either 'default' or 'dedicated'."
  }
}

variable "manage_default_security_group" {
  type        = bool
  description = "Whether to adopt and lock down the VPC default security group with zero ingress or egress rules."
  default     = true
  nullable    = false
}

variable "tags" {
  type        = map(string)
  description = "Common tags applied to all taggable resources created by this module."
  default     = {}
  nullable    = false
}

variable "vpc_tags" {
  type        = map(string)
  description = "Additional tags merged onto the VPC resource."
  default     = {}
  nullable    = false
}

variable "public_subnet_tags" {
  type        = map(string)
  description = "Additional tags merged onto all public subnets (before per-subnet tags)."
  default     = {}
  nullable    = false
}

variable "private_subnet_tags" {
  type        = map(string)
  description = "Additional tags merged onto all private subnets (before per-subnet tags)."
  default     = {}
  nullable    = false
}

variable "database_subnet_tags" {
  type        = map(string)
  description = "Additional tags merged onto all database subnets (before per-subnet tags)."
  default     = {}
  nullable    = false
}
