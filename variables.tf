variable "aws_region" {
  description = "AWS region for the S3 origin. CloudFront is a global service."
  type        = string
  default     = "ap-south-2"
}

variable "project_name" {
  description = "Lowercase project identifier used in the globally unique bucket name."
  type        = string
  default     = "terraform-course-project-1"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,52}[a-z0-9]$", var.project_name)) && length(var.project_name) <= 54
    error_message = "project_name must be 3-54 lowercase letters, numbers, or hyphens and start/end with a letter or number."
  }
}

variable "tags" {
  description = "Tags applied to supported AWS resources."
  type        = map(string)
  default = {
    ManagedBy   = "Terraform"
    Project     = "p1-s3-ai"
    Environment = "production"
  }
}

variable "price_class" {
  description = "CloudFront price class. Use PriceClass_All for global edge coverage."
  type        = string
  default     = "PriceClass_100"
  validation {
    condition     = contains(["PriceClass_100", "PriceClass_200", "PriceClass_All"], var.price_class)
    error_message = "price_class must be PriceClass_100, PriceClass_200, or PriceClass_All."
  }
}

variable "cloudfront_minimum_protocol_version" {
  description = "Minimum viewer TLS version supported by CloudFront."
  type        = string
  default     = "TLSv1.2_2021"
}

variable "content_path" {
  description = "Path to the static site content directory, relative to this Terraform root."
  type        = string
  default     = "build"
}

variable "enable_deletion_protection" {
  description = "Prevent accidental Terraform destruction of the site bucket and distribution."
  type        = bool
  default     = true
}
