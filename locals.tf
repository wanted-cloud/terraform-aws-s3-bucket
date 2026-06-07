locals {
  // Here you can define module metadata
  definitions = {
    tags = {
      ManagedBy             = "Terraform"
      "wanted-cloud:module" = "terraform-aws-s3-bucket"
      "wanted-cloud:tier"   = "T3.01"
    }
    validator_expressions = {
      // AWS S3 Bucket resource
      // Conservative bucket-name regex (3-63 chars, lowercase alnum + dot +
      // hyphen). AWS enforces a few additional rules beyond this (no leading
      // hyphen, no consecutive dots, no IP-like names, no `xn--` prefix, etc.)
      // — those are reported by the S3 API at create time. This regex catches
      // the obvious mistakes at plan time without false positives on
      // legitimate names.
      aws_s3_bucket_name = "^[a-z0-9.-]{3,63}$"
      // Marker-only entry: the XOR(bucket, bucket_prefix) check is computed in
      // the variable validator condition directly; this key exists so the
      // error_message can be sourced from metadata like every other validator.
      aws_s3_bucket_name_xor = "xor"
      // Versioning status enum — comma-separated, consumed via split(",", ...)
      // in the validator condition. "Disabled" is accepted by the provider
      // schema but is a no-op (matches the default un-managed state).
      aws_s3_bucket_versioning_status = "Enabled,Suspended,Disabled"
      // MFA delete enum — when set to "Enabled" requires the ROOT account's
      // MFA token on every delete + version change. Almost always operationally
      // infeasible; gate carefully.
      aws_s3_bucket_versioning_mfa_delete = "Enabled,Disabled"
      // Object ownership enum. BucketOwnerEnforced disables ACLs entirely
      // (AWS-recommended modern default). ObjectWriter / BucketOwnerPreferred
      // are legacy ACL-aware modes kept for compatibility with patterns like
      // CloudTrail / ELB log delivery that still write objects with ACLs.
      aws_s3_bucket_object_ownership = "BucketOwnerEnforced,BucketOwnerPreferred,ObjectWriter"
      // Object lock retention mode enum. COMPLIANCE retention cannot be
      // shortened or removed by ANYONE, including AWS root — handle with care.
      aws_s3_bucket_object_lock_mode = "GOVERNANCE,COMPLIANCE"
      // Object lock retention days soft ceiling (100 years). AWS does not
      // enforce a hard maximum on `days` but values above 100 years are
      // almost certainly typos.
      aws_s3_bucket_object_lock_days_max = "36500"
      // KMS key ARN format for customer-managed key passthrough on SSE-KMS.
      // Null-tolerant in the variable validator (default SSE-S3 path uses null).
      aws_s3_bucket_kms_key_arn = "^arn:aws[a-zA-Z-]*:kms:[a-z0-9-]+:[0-9]{12}:key/.+$"
      // Marker-only entry: the cross-variable check "if object_lock_enabled
      // then versioning_status must be Enabled" is computed inline in the
      // versioning_status validator condition; this key exists so the
      // error_message can be sourced from metadata like every other validator.
      aws_s3_bucket_object_lock_requires_versioning = "marker"
    }
    validator_error_messages = {
      // AWS S3 Bucket resource
      aws_s3_bucket_name                            = "bucket name must be 3-63 characters and contain only lowercase letters, digits, dots, and hyphens. Bucket names are globally unique across all AWS accounts — collisions cause apply failures. AWS enforces a few additional rules (no leading hyphen, no consecutive dots, no IP-like names, no 'xn--' prefix) reported at create time."
      aws_s3_bucket_name_xor                        = "Exactly one of var.bucket or var.bucket_prefix must be set (they are mutually exclusive)."
      aws_s3_bucket_versioning_status               = "versioning_status must be one of 'Enabled', 'Suspended', or 'Disabled'. CIS Benchmark recommends 'Enabled'. Note: object lock requires versioning_status='Enabled'."
      aws_s3_bucket_versioning_mfa_delete           = "versioning_mfa_delete must be one of 'Enabled' or 'Disabled'. WARNING: enabling MFA delete requires the ROOT account's MFA token on every delete + version change and is almost always operationally infeasible."
      aws_s3_bucket_object_ownership                = "object_ownership must be one of 'BucketOwnerEnforced' (recommended; disables ACLs entirely), 'BucketOwnerPreferred', or 'ObjectWriter'. The legacy ACL-aware modes are only needed for compatibility patterns like CloudTrail / ELB log delivery."
      aws_s3_bucket_object_lock_mode                = "object_lock_default_retention_mode must be one of 'GOVERNANCE' or 'COMPLIANCE'. COMPLIANCE retention cannot be shortened or removed by ANYONE, including AWS root — handle with care."
      aws_s3_bucket_object_lock_days_max            = "object_lock_default_retention_days must be 36500 (100 years) or fewer. AWS does not enforce a hard maximum, but values above 100 years are almost certainly typos."
      aws_s3_bucket_kms_key_arn                     = "kms_key_arn must be a valid KMS key ARN of the form 'arn:aws:kms:<region>:<12-digit-account-id>:key/<key-id>'. Pass null (the default) to use SSE-S3 AES-256 (AWS-managed)."
      aws_s3_bucket_object_lock_requires_versioning = "object_lock_enabled=true requires versioning_status='Enabled'. Object Lock cannot operate on a non-versioned bucket — AWS S3 enforces this at the API level, the module enforces it at plan time."
    }
  }

  // Computed flag: caller passed a customer-managed KMS key. Drives the
  // SSE-KMS vs SSE-S3 branch inside the SSE configuration resource.
  has_kms_key = var.kms_key_arn != null && var.kms_key_arn != ""
}
