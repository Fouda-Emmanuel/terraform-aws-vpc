# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Initial `terraform-aws-vpc` module implementation targeting Terraform `>= 1.9.0` and AWS Provider `>= 5.0, < 7.0`.
- Explicit tiered subnet inputs (`public_subnets`, `private_subnets`, `database_subnets`) with `for_each` resource addressing and pure-HCL CIDR syntax, `/16`–`/28` bounds, VPC containment, and non-overlap validation.
- NAT Gateway modes (`none` default, `single`, `per_az`) supporting both module-managed Elastic IPs and caller-provided `nat_eip_allocation_ids`.
- Default security group lockdown (`manage_default_security_group = true` by default) and isolated database route table without a default internet route.
- Runnable `examples/basic` and `examples/complete` examples.
- Offline `terraform test` suite (`tests/unit_*.tftest.hcl`) using `mock_provider "aws"`.
- GitHub Actions CI pipeline for formatting, validation, `5.x`/`6.x` provider matrix testing, `TFLint`, `Trivy`, and `terraform-docs` verification.
