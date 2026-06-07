variable "bucket" {
  description = "Explicit S3 bucket name. 3-63 characters, lowercase letters / digits / dots / hyphens. **Globally unique across all AWS accounts** — collisions cause apply failures with non-obvious errors. Mutually exclusive with var.bucket_prefix — exactly one of the two must be set. Changing this value forces replacement (which destroys the bucket and every object in it; combine with `force_destroy = false` to keep that destructive)."
  type        = string
  default     = null

  validation {
    condition     = var.bucket == null || can(regex(local.metadata.validator_expressions["aws_s3_bucket_name"], var.bucket == null ? "" : var.bucket))
    error_message = local.metadata.validator_error_messages["aws_s3_bucket_name"]
  }
}

variable "bucket_prefix" {
  description = "Prefix used by AWS to generate a unique bucket name (a 26-character random suffix is appended). Mutually exclusive with var.bucket — exactly one of the two must be set. Prefer this when the bucket is one of N parallel instances that need a guaranteed-unique name and the final name does not need to be human-memorable."
  type        = string
  default     = null

  validation {
    condition     = var.bucket_prefix == null || can(regex(local.metadata.validator_expressions["aws_s3_bucket_name"], var.bucket_prefix == null ? "" : var.bucket_prefix))
    error_message = local.metadata.validator_error_messages["aws_s3_bucket_name"]
  }

  # Cross-variable XOR check: exactly one of bucket / bucket_prefix must be
  # set. The condition is computed inline; the human-readable message is
  # sourced from metadata under the marker key `aws_s3_bucket_name_xor`.
  validation {
    condition     = (var.bucket == null) != (var.bucket_prefix == null)
    error_message = local.metadata.validator_error_messages["aws_s3_bucket_name_xor"]
  }
}

variable "force_destroy" {
  description = "When true, allows `terraform destroy` to delete the bucket even if it contains objects (every object is deleted first). Default false — the safe choice for production. WARNING: `force_destroy = true` bypasses object-lock retention only for GOVERNANCE mode with the `s3:BypassGovernanceRetention` permission; COMPLIANCE-locked objects still cannot be deleted before their retention date even with this flag set."
  type        = bool
  default     = false
}

variable "object_lock_enabled" {
  description = "Enable S3 Object Lock on the bucket. **IMMUTABLE after bucket creation** — once a bucket is created without object lock, it cannot be retrofitted; once created with object lock, the flag cannot be removed. The flag must be set at bucket-creation time on the parent `aws_s3_bucket` resource. Object Lock additionally requires versioning to be enabled (the module enforces this at plan time and orders the object-lock-configuration resource after the versioning resource)."
  type        = bool
  default     = false
}

variable "versioning_status" {
  description = "S3 versioning state. One of 'Enabled' (CIS-recommended default), 'Suspended' (keep historical versions but stop creating new ones), or 'Disabled' (matches the un-managed default; not recommended for production). When `object_lock_enabled = true` this MUST be 'Enabled' — the module enforces it at plan time."
  type        = string
  default     = "Enabled"

  validation {
    condition     = contains(split(",", local.metadata.validator_expressions["aws_s3_bucket_versioning_status"]), var.versioning_status)
    error_message = local.metadata.validator_error_messages["aws_s3_bucket_versioning_status"]
  }

  # Cross-variable check: object lock requires versioning. The S3 API rejects
  # an object-lock configuration on a non-versioned bucket; surface the error
  # at plan time so the operator gets a clear message instead of a noisy
  # apply-time failure.
  validation {
    condition     = !var.object_lock_enabled || var.versioning_status == "Enabled"
    error_message = local.metadata.validator_error_messages["aws_s3_bucket_object_lock_requires_versioning"]
  }
}

variable "versioning_mfa_delete" {
  description = "MFA Delete state for versioning. One of 'Enabled' or 'Disabled'. Default 'Disabled' — enabling MFA Delete requires the ROOT account's MFA token on every delete + version change and on every Terraform-driven config flip, which is almost always operationally infeasible. Flip to 'Enabled' only with a documented break-glass procedure."
  type        = string
  default     = "Disabled"

  validation {
    condition     = contains(split(",", local.metadata.validator_expressions["aws_s3_bucket_versioning_mfa_delete"]), var.versioning_mfa_delete)
    error_message = local.metadata.validator_error_messages["aws_s3_bucket_versioning_mfa_delete"]
  }
}

variable "kms_key_arn" {
  description = "ARN of a customer-managed AWS KMS key to use for server-side encryption (SSE-KMS). When null (the default) the bucket falls back to SSE-S3 with AWS-managed AES-256 keys — secure, free, and adequate for most workloads. Set this to a CMK ARN when you need per-object key auditability, key rotation under your control, or cross-account encryption boundaries. SSE-KMS adds ~$0.30 per 10k S3 requests; var.bucket_key_enabled mitigates that ~90%."
  type        = string
  default     = null

  validation {
    condition     = var.kms_key_arn == null || can(regex(local.metadata.validator_expressions["aws_s3_bucket_kms_key_arn"], var.kms_key_arn == null ? "" : var.kms_key_arn))
    error_message = local.metadata.validator_error_messages["aws_s3_bucket_kms_key_arn"]
  }
}

variable "bucket_key_enabled" {
  description = "Enable S3 Bucket Keys. When true, S3 generates a short-lived bucket-scoped data key from the configured KMS CMK and reuses it across requests, reducing KMS API calls by ~90% and cutting SSE-KMS request costs proportionally. Default true. Has no effect when the bucket uses SSE-S3 (var.kms_key_arn is null) — the flag is silently accepted by the API in that case."
  type        = bool
  default     = true
}

variable "block_public_acls" {
  description = "PublicAccessBlock: reject PUT requests that include public ACLs (canned or explicit). Default true — CIS-recommended secure default. Flip to false only when you have a documented, audited reason (e.g. CloudFront origin access pattern that pre-dates Origin Access Control)."
  type        = bool
  default     = true
}

variable "block_public_policy" {
  description = "PublicAccessBlock: reject bucket policies that grant public access. Default true — CIS-recommended secure default. Even with this true, a bucket policy that grants `Principal: *` will fail to apply."
  type        = bool
  default     = true
}

variable "ignore_public_acls" {
  description = "PublicAccessBlock: ignore any public ACLs already present on the bucket or its objects (treat them as if they were private). Default true — CIS-recommended secure default. Combined with var.block_public_acls this both prevents new public ACLs AND neutralizes any that slipped through historically."
  type        = bool
  default     = true
}

variable "restrict_public_buckets" {
  description = "PublicAccessBlock: restrict access via bucket policies that grant public access to ONLY AWS service principals and authorized users within the account, even if the policy itself technically allows broader access. Default true — CIS-recommended secure default."
  type        = bool
  default     = true
}

variable "object_ownership" {
  description = "Bucket ownership controls. One of: 'BucketOwnerEnforced' (recommended; disables ACLs entirely — every object is owned by the bucket owner, no per-object ACL evaluation, simplest mental model), 'BucketOwnerPreferred' (legacy ACL-aware; objects uploaded with the `bucket-owner-full-control` canned ACL transfer ownership), 'ObjectWriter' (legacy ACL-aware; the uploader owns the object). Default 'BucketOwnerEnforced'. WARNING: legacy AWS log delivery patterns (CloudTrail, ELB access logs, S3 server access logs) that write objects with ACLs may require 'BucketOwnerPreferred' instead — see the modern bucket-policy alternative in the AWS docs first."
  type        = string
  default     = "BucketOwnerEnforced"

  validation {
    condition     = contains(split(",", local.metadata.validator_expressions["aws_s3_bucket_object_ownership"]), var.object_ownership)
    error_message = local.metadata.validator_error_messages["aws_s3_bucket_object_ownership"]
  }
}

variable "object_lock_default_retention_mode" {
  description = "Default retention mode applied to new objects when object lock is enabled. One of 'GOVERNANCE' (users with `s3:BypassGovernanceRetention` can shorten / remove) or 'COMPLIANCE' (immutable for the retention period — nobody, including AWS root, can shorten or remove). Only used when `object_lock_enabled = true`. Null disables the default retention rule (lock is still on; per-object retention can be set at PutObject time)."
  type        = string
  default     = null

  validation {
    condition     = var.object_lock_default_retention_mode == null || contains(split(",", local.metadata.validator_expressions["aws_s3_bucket_object_lock_mode"]), var.object_lock_default_retention_mode == null ? "" : var.object_lock_default_retention_mode)
    error_message = local.metadata.validator_error_messages["aws_s3_bucket_object_lock_mode"]
  }
}

variable "object_lock_default_retention_days" {
  description = "Default retention period in DAYS for object lock. Mutually exclusive with var.object_lock_default_retention_years at the AWS API level — set exactly one. Validated 1-36500 (100 years). Only used when `object_lock_enabled = true` and `object_lock_default_retention_mode` is set."
  type        = number
  default     = null

  validation {
    condition     = var.object_lock_default_retention_days == null || (var.object_lock_default_retention_days != null && var.object_lock_default_retention_days >= 1 && var.object_lock_default_retention_days <= tonumber(local.metadata.validator_expressions["aws_s3_bucket_object_lock_days_max"]))
    error_message = local.metadata.validator_error_messages["aws_s3_bucket_object_lock_days_max"]
  }
}

variable "object_lock_default_retention_years" {
  description = "Default retention period in YEARS for object lock. Mutually exclusive with var.object_lock_default_retention_days at the AWS API level — set exactly one. Only used when `object_lock_enabled = true` and `object_lock_default_retention_mode` is set. The XOR is enforced by the S3 API at apply time."
  type        = number
  default     = null
}

variable "tags" {
  description = "Tags applied to the S3 bucket. Merged with module-level wanted-cloud:* tags (lower precedence) — caller tags win on key conflict. None of the companion resources (versioning, SSE config, public-access block, ownership controls, object-lock configuration) expose a `tags` argument in the AWS provider schema — only the parent bucket is taggable."
  type        = map(string)
  default     = {}
}
