# Non-secret values used for local and GitHub Actions production plans.
aws_region   = "eu-west-1"
project_name = "terraform-course-project-1"

tags = {
  ManagedBy   = "Terraform"
  Project     = "p1-s3-ai"
  Environment = "production"
  Owner       = "platform-team"
}
