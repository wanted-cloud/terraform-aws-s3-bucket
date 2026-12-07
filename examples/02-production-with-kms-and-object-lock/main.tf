terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.100.0"
    }
  }
}

# Production-shape example: a named bucket with customer-managed KMS
# encryption (SSE-KMS), Object Lock in COMPLIANCE mode with a 30-day default
# retention, and `force_destroy = false`. All four public-access-block flags
# and BucketOwnerEnforced ownership are inherited from the module defaults.
#
# WARNING: COMPLIANCE-mode retention cannot be shortened or removed by
# ANYONE (including AWS root) for the duration of the retention period. Use
# GOVERNANCE mode in non-production. The placeholder KMS key ARN below must
# be replaced with a real key in your account before applying.
module "bucket" {
  source = "../.."

  bucket = "wanted-cloud-prod-example-archive"

  # Customer-managed KMS key — replace with a real ARN before applying.
  # `bucket_key_enabled = true` (the default) keeps SSE-KMS request costs
  # ~90% lower than the per-request KMS pricing baseline.
  kms_key_arn = "arn:aws:kms:us-east-1:111111111111:key/00000000-0000-0000-0000-000000000000"

  # Object Lock: enabled at bucket creation (immutable post-creation).
  # Requires versioning_status = "Enabled" — the module enforces this at
  # plan time via a cross-variable validator on versioning_status.
  object_lock_enabled                = true
  object_lock_default_retention_mode = "COMPLIANCE"
  object_lock_default_retention_days = 30

  # Production safety: never destroy a bucket that still has objects.
  force_destroy = false

  tags = {
    Environment = "production"
    Owner       = "platform-team"
    Compliance  = "sox"
    Purpose     = "audit-log-archive"
  }
}
