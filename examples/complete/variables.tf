variable "aws_region" {
  type        = string
  description = "AWS region for the example provider configuration."
  default     = "us-east-1"
}

variable "name" {
  type        = string
  description = "Name prefix for the complete example VPC."
  default     = "complete-vpc"
}

variable "nat_eip_allocation_ids" {
  type        = map(string)
  description = "Optional existing EIP allocation IDs keyed by Availability Zone."
  default     = {}
}
