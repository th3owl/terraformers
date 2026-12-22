output "website_url" {
  description = "HTTPS URL for the CloudFront website distribution."
  value       = "https://${aws_cloudfront_distribution.site.domain_name}"
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution identifier, useful for cache invalidations."
  value       = aws_cloudfront_distribution.site.id
}

output "origin_bucket_name" {
  description = "Private S3 origin bucket name."
  value       = aws_s3_bucket.site.id
}
