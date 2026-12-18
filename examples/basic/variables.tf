variable "aws_region" {
  type        = string
  description = "AWS region for the example provider configuration."
  default     = "us-east-1"
}

variable "name" {
  type        = string
  description = "Name prefix for the example VPC."
  default     = "basic-vpc"
}
