output "id" {
  description = "S3 bucket id. For S3 buckets this is the same value as `bucket` (AWS uses the bucket name as its primary identifier). Use `arn` for cross-service references and IAM policy `Resource` blocks."
  value       = aws_s3_bucket.this.id
}

output "arn" {
  description = "ARN of the S3 bucket (format: `arn:aws:s3:::<bucket-name>`). The canonical reference for IAM policy `Resource` blocks, bucket policy `Resource` blocks, replication source/destination, and SNS / SQS / Lambda notification configurations. Note S3 ARNs do NOT include account or region — bucket names are globally unique."
  value       = aws_s3_bucket.this.arn
}

output "bucket" {
  description = "Resolved S3 bucket name. When var.bucket_prefix is used, AWS appends a 26-character random suffix and the final name is only known after apply — read it from this output."
  value       = aws_s3_bucket.this.bucket
}

output "bucket_domain_name" {
  description = "Public DNS name of the bucket (format: `<bucket-name>.s3.amazonaws.com`). Use for path-style URLs in legacy clients. Prefer `bucket_regional_domain_name` for everything modern — it avoids a cross-region redirect."
  value       = aws_s3_bucket.this.bucket_domain_name
}

output "bucket_regional_domain_name" {
  description = "Region-qualified public DNS name of the bucket (format: `<bucket-name>.s3.<region>.amazonaws.com`). The recommended endpoint for application traffic — skips the cross-region redirect that `bucket_domain_name` triggers. Also the canonical origin domain when using S3 as a CloudFront origin (with Origin Access Control)."
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}

output "hosted_zone_id" {
  description = "Route 53 hosted zone id for the S3 endpoint in this bucket's region. The value consumers need when creating a Route 53 ALIAS record pointing at the bucket (for static website hosting or S3 transfer acceleration aliases). Not to be confused with the bucket's own ARN — this is AWS's published per-region hosted zone."
  value       = aws_s3_bucket.this.hosted_zone_id
}

output "region" {
  description = "AWS region the bucket lives in (e.g. `us-east-1`). Surfaced for downstream tooling that needs to construct region-aware endpoints, cross-region replication topology, or sigv4-signed requests."
  value       = aws_s3_bucket.this.region
}

output "versioning_status" {
  description = "Effective versioning status as configured by `aws_s3_bucket_versioning` (one of `Enabled`, `Suspended`, `Disabled`). Pass-through of var.versioning_status — surfaced as an output so consumers can assert the state without re-reading the variable."
  value       = aws_s3_bucket_versioning.this.versioning_configuration[0].status
}

output "encryption_algorithm" {
  description = "Effective server-side encryption algorithm (`aws:kms` when var.kms_key_arn is set, `AES256` otherwise). Useful for compliance assertions in test suites and for downstream consumers that need to know which encryption mode applies (e.g. cross-account copy operations have different IAM requirements for SSE-KMS vs SSE-S3)."
  value       = local.has_kms_key ? "aws:kms" : "AES256"
}

output "kms_key_arn" {
  description = "Pass-through of var.kms_key_arn — the customer-managed KMS key ARN used for SSE-KMS, or null when the bucket is encrypted with SSE-S3 (AES256, AWS-managed). Use null-checks in consumers that branch on encryption mode."
  value       = var.kms_key_arn
}

output "object_lock_enabled" {
  description = "Whether S3 Object Lock is enabled on the bucket. **Immutable after bucket creation** — the value reflects the flag set at bucket-creation time and cannot be changed by re-applying. Surfaced as an output for downstream consumers that need to know whether the bucket is WORM-compliant."
  value       = aws_s3_bucket.this.object_lock_enabled
}

output "tags_all" {
  description = "Full tag set on the bucket, including any provider-level default tags inherited from the AWS provider's `default_tags` block. Use this output (not var.tags) when asserting the effective tag state, e.g. in org-level tag-policy compliance checks. None of the companion resources are taggable in the v5.x provider schema — only the bucket itself."
  value       = aws_s3_bucket.this.tags_all
}
