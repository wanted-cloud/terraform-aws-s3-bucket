/*
 * # wanted-cloud/terraform-aws-s3-bucket
 *
 * Terraform building block managing an AWS S3 bucket plus its five mandatory companion resources for production-grade hygiene: versioning, server-side encryption, public-access block, ownership controls, and (optionally) object lock. CIS-aligned secure defaults out of the box.
 */

resource "aws_s3_bucket" "this" {
  bucket              = var.bucket
  bucket_prefix       = var.bucket_prefix
  force_destroy       = var.force_destroy
  object_lock_enabled = var.object_lock_enabled

  tags = merge(local.metadata.tags, var.tags)

  # `aws_s3_bucket` exposes a full timeouts {} block (create/read/update/delete)
  # — verified via `terraform providers schema -json`. None of the five
  # companion resources below expose timeouts in the v5.x provider schema, so
  # they cannot be wired with one. Resource-type-keyed overrides remain
  # surfaced through var.metadata.resource_timeouts for cross-module
  # consistency; only the bucket itself reads them.
  timeouts {
    create = try(local.metadata.resource_timeouts["aws_s3_bucket"]["create"], local.metadata.resource_timeouts["default"]["create"])
    read   = try(local.metadata.resource_timeouts["aws_s3_bucket"]["read"], local.metadata.resource_timeouts["default"]["read"])
    update = try(local.metadata.resource_timeouts["aws_s3_bucket"]["update"], local.metadata.resource_timeouts["default"]["update"])
    delete = try(local.metadata.resource_timeouts["aws_s3_bucket"]["delete"], local.metadata.resource_timeouts["default"]["delete"])
  }
}

# Versioning — always created (Enabled by default, per CIS recommendation).
# Object Lock requires this resource to be "Enabled" (the module validates
# that combination at plan time via a cross-variable condition on
# var.versioning_status).
resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status     = var.versioning_status
    mfa_delete = var.versioning_mfa_delete
  }

  # NOTE: `aws_s3_bucket_versioning` does not expose a `timeouts {}` block in
  # the AWS provider schema (v5.x) — verified via `terraform providers schema
  # -json`.
}

# Server-side encryption — always created. SSE-S3 (AES256, AWS-managed) by
# default; switches to SSE-KMS when var.kms_key_arn is non-null. Bucket Keys
# enabled by default to keep SSE-KMS request costs sane.
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = local.has_kms_key ? "aws:kms" : "AES256"
      kms_master_key_id = local.has_kms_key ? var.kms_key_arn : null
    }
    bucket_key_enabled = var.bucket_key_enabled
  }

  # NOTE: `aws_s3_bucket_server_side_encryption_configuration` does not
  # expose a `timeouts {}` block in the AWS provider schema (v5.x) — verified
  # via `terraform providers schema -json`.
}

# PublicAccessBlock — always created. All four flags default to true (CIS).
resource "aws_s3_bucket_public_access_block" "this" {
  bucket = aws_s3_bucket.this.id

  block_public_acls       = var.block_public_acls
  block_public_policy     = var.block_public_policy
  ignore_public_acls      = var.ignore_public_acls
  restrict_public_buckets = var.restrict_public_buckets

  # NOTE: `aws_s3_bucket_public_access_block` does not expose a `timeouts {}`
  # block in the AWS provider schema (v5.x) — verified via `terraform
  # providers schema -json`.
}

# Ownership controls — always created. BucketOwnerEnforced (default) disables
# ACLs entirely, the AWS-recommended modern posture.
resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    object_ownership = var.object_ownership
  }

  # NOTE: `aws_s3_bucket_ownership_controls` does not expose a `timeouts {}`
  # block in the AWS provider schema (v5.x) — verified via `terraform
  # providers schema -json`.
}

# Object Lock — conditionally created when var.object_lock_enabled = true.
# The flag on the parent bucket (above) is immutable post-creation; this
# configuration resource sets the default retention rule used at PutObject
# time. Depends on versioning being established first (the S3 API rejects
# object-lock configuration on a non-versioned bucket).
resource "aws_s3_bucket_object_lock_configuration" "this" {
  count = var.object_lock_enabled ? 1 : 0

  bucket = aws_s3_bucket.this.id

  rule {
    default_retention {
      mode  = var.object_lock_default_retention_mode
      days  = var.object_lock_default_retention_days
      years = var.object_lock_default_retention_years
    }
  }

  depends_on = [aws_s3_bucket_versioning.this]

  # NOTE: `aws_s3_bucket_object_lock_configuration` does not expose a
  # `timeouts {}` block in the AWS provider schema (v5.x) — verified via
  # `terraform providers schema -json`.
}
