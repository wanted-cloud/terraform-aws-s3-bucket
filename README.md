<!-- BEGIN_TF_DOCS -->
# wanted-cloud/terraform-aws-s3-bucket

Terraform building block managing an AWS S3 bucket plus its five mandatory companion resources for production-grade hygiene: versioning, server-side encryption, public-access block, ownership controls, and (optionally) object lock. CIS-aligned secure defaults out of the box.

## Table of contents

- [Requirements](#requirements)
- [Providers](#providers)
- [Variables](#inputs)
- [Outputs](#outputs)
- [Resources](#resources)
- [Usage](#usage)
- [Importing existing resources](#importing-existing-resources)
- [Gotchas](#gotchas)
- [Contributing](#contributing)

## Requirements

The following requirements are needed by this module:

- <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) (>= 1.9)

- <a name="requirement_aws"></a> [aws](#requirement\_aws) (5.100.0)

## Providers

The following providers are used by this module:

- <a name="provider_aws"></a> [aws](#provider\_aws) (5.100.0)

## Required Inputs

No required inputs.

## Optional Inputs

The following input variables are optional (have default values):

### <a name="input_block_public_acls"></a> [block\_public\_acls](#input\_block\_public\_acls)

Description: PublicAccessBlock: reject PUT requests that include public ACLs (canned or explicit). Default true — CIS-recommended secure default. Flip to false only when you have a documented, audited reason (e.g. CloudFront origin access pattern that pre-dates Origin Access Control).

Type: `bool`

Default: `true`

### <a name="input_block_public_policy"></a> [block\_public\_policy](#input\_block\_public\_policy)

Description: PublicAccessBlock: reject bucket policies that grant public access. Default true — CIS-recommended secure default. Even with this true, a bucket policy that grants `Principal: *` will fail to apply.

Type: `bool`

Default: `true`

### <a name="input_bucket"></a> [bucket](#input\_bucket)

Description: Explicit S3 bucket name. 3-63 characters, lowercase letters / digits / dots / hyphens. **Globally unique across all AWS accounts** — collisions cause apply failures with non-obvious errors. Mutually exclusive with var.bucket\_prefix — exactly one of the two must be set. Changing this value forces replacement (which destroys the bucket and every object in it; combine with `force_destroy = false` to keep that destructive).

Type: `string`

Default: `null`

### <a name="input_bucket_key_enabled"></a> [bucket\_key\_enabled](#input\_bucket\_key\_enabled)

Description: Enable S3 Bucket Keys. When true, S3 generates a short-lived bucket-scoped data key from the configured KMS CMK and reuses it across requests, reducing KMS API calls by ~90% and cutting SSE-KMS request costs proportionally. Default true. Has no effect when the bucket uses SSE-S3 (var.kms\_key\_arn is null) — the flag is silently accepted by the API in that case.

Type: `bool`

Default: `true`

### <a name="input_bucket_prefix"></a> [bucket\_prefix](#input\_bucket\_prefix)

Description: Prefix used by AWS to generate a unique bucket name (a 26-character random suffix is appended). Mutually exclusive with var.bucket — exactly one of the two must be set. Prefer this when the bucket is one of N parallel instances that need a guaranteed-unique name and the final name does not need to be human-memorable.

Type: `string`

Default: `null`

### <a name="input_force_destroy"></a> [force\_destroy](#input\_force\_destroy)

Description: When true, allows `terraform destroy` to delete the bucket even if it contains objects (every object is deleted first). Default false — the safe choice for production. WARNING: `force_destroy = true` bypasses object-lock retention only for GOVERNANCE mode with the `s3:BypassGovernanceRetention` permission; COMPLIANCE-locked objects still cannot be deleted before their retention date even with this flag set.

Type: `bool`

Default: `false`

### <a name="input_ignore_public_acls"></a> [ignore\_public\_acls](#input\_ignore\_public\_acls)

Description: PublicAccessBlock: ignore any public ACLs already present on the bucket or its objects (treat them as if they were private). Default true — CIS-recommended secure default. Combined with var.block\_public\_acls this both prevents new public ACLs AND neutralizes any that slipped through historically.

Type: `bool`

Default: `true`

### <a name="input_kms_key_arn"></a> [kms\_key\_arn](#input\_kms\_key\_arn)

Description: ARN of a customer-managed AWS KMS key to use for server-side encryption (SSE-KMS). When null (the default) the bucket falls back to SSE-S3 with AWS-managed AES-256 keys — secure, free, and adequate for most workloads. Set this to a CMK ARN when you need per-object key auditability, key rotation under your control, or cross-account encryption boundaries. SSE-KMS adds ~$0.30 per 10k S3 requests; var.bucket\_key\_enabled mitigates that ~90%.

Type: `string`

Default: `null`

### <a name="input_metadata"></a> [metadata](#input\_metadata)

Description: Metadata definitions for the module, this is optional construct allowing override of the module defaults defintions of validation expressions, error messages, resource timeouts and default tags.

Type:

```hcl
object({
    resource_timeouts = optional(
      map(
        object({
          create = optional(string, "30m")
          read   = optional(string, "5m")
          update = optional(string, "30m")
          delete = optional(string, "30m")
        })
      ), {}
    )
    tags                     = optional(map(string), {})
    validator_error_messages = optional(map(string), {})
    validator_expressions    = optional(map(string), {})
  })
```

Default: `{}`

### <a name="input_object_lock_default_retention_days"></a> [object\_lock\_default\_retention\_days](#input\_object\_lock\_default\_retention\_days)

Description: Default retention period in DAYS for object lock. Mutually exclusive with var.object\_lock\_default\_retention\_years at the AWS API level — set exactly one. Validated 1-36500 (100 years). Only used when `object_lock_enabled = true` and `object_lock_default_retention_mode` is set.

Type: `number`

Default: `null`

### <a name="input_object_lock_default_retention_mode"></a> [object\_lock\_default\_retention\_mode](#input\_object\_lock\_default\_retention\_mode)

Description: Default retention mode applied to new objects when object lock is enabled. One of 'GOVERNANCE' (users with `s3:BypassGovernanceRetention` can shorten / remove) or 'COMPLIANCE' (immutable for the retention period — nobody, including AWS root, can shorten or remove). Only used when `object_lock_enabled = true`. Null disables the default retention rule (lock is still on; per-object retention can be set at PutObject time).

Type: `string`

Default: `null`

### <a name="input_object_lock_default_retention_years"></a> [object\_lock\_default\_retention\_years](#input\_object\_lock\_default\_retention\_years)

Description: Default retention period in YEARS for object lock. Mutually exclusive with var.object\_lock\_default\_retention\_days at the AWS API level — set exactly one. Only used when `object_lock_enabled = true` and `object_lock_default_retention_mode` is set. The XOR is enforced by the S3 API at apply time.

Type: `number`

Default: `null`

### <a name="input_object_lock_enabled"></a> [object\_lock\_enabled](#input\_object\_lock\_enabled)

Description: Enable S3 Object Lock on the bucket. **IMMUTABLE after bucket creation** — once a bucket is created without object lock, it cannot be retrofitted; once created with object lock, the flag cannot be removed. The flag must be set at bucket-creation time on the parent `aws_s3_bucket` resource. Object Lock additionally requires versioning to be enabled (the module enforces this at plan time and orders the object-lock-configuration resource after the versioning resource).

Type: `bool`

Default: `false`

### <a name="input_object_ownership"></a> [object\_ownership](#input\_object\_ownership)

Description: Bucket ownership controls. One of: 'BucketOwnerEnforced' (recommended; disables ACLs entirely — every object is owned by the bucket owner, no per-object ACL evaluation, simplest mental model), 'BucketOwnerPreferred' (legacy ACL-aware; objects uploaded with the `bucket-owner-full-control` canned ACL transfer ownership), 'ObjectWriter' (legacy ACL-aware; the uploader owns the object). Default 'BucketOwnerEnforced'. WARNING: legacy AWS log delivery patterns (CloudTrail, ELB access logs, S3 server access logs) that write objects with ACLs may require 'BucketOwnerPreferred' instead — see the modern bucket-policy alternative in the AWS docs first.

Type: `string`

Default: `"BucketOwnerEnforced"`

### <a name="input_restrict_public_buckets"></a> [restrict\_public\_buckets](#input\_restrict\_public\_buckets)

Description: PublicAccessBlock: restrict access via bucket policies that grant public access to ONLY AWS service principals and authorized users within the account, even if the policy itself technically allows broader access. Default true — CIS-recommended secure default.

Type: `bool`

Default: `true`

### <a name="input_tags"></a> [tags](#input\_tags)

Description: Tags applied to the S3 bucket. Merged with module-level wanted-cloud:* tags (lower precedence) — caller tags win on key conflict. None of the companion resources (versioning, SSE config, public-access block, ownership controls, object-lock configuration) expose a `tags` argument in the AWS provider schema — only the parent bucket is taggable.

Type: `map(string)`

Default: `{}`

### <a name="input_versioning_mfa_delete"></a> [versioning\_mfa\_delete](#input\_versioning\_mfa\_delete)

Description: MFA Delete state for versioning. One of 'Enabled' or 'Disabled'. Default 'Disabled' — enabling MFA Delete requires the ROOT account's MFA token on every delete + version change and on every Terraform-driven config flip, which is almost always operationally infeasible. Flip to 'Enabled' only with a documented break-glass procedure.

Type: `string`

Default: `"Disabled"`

### <a name="input_versioning_status"></a> [versioning\_status](#input\_versioning\_status)

Description: S3 versioning state. One of 'Enabled' (CIS-recommended default), 'Suspended' (keep historical versions but stop creating new ones), or 'Disabled' (matches the un-managed default; not recommended for production). When `object_lock_enabled = true` this MUST be 'Enabled' — the module enforces it at plan time.

Type: `string`

Default: `"Enabled"`

## Outputs

The following outputs are exported:

### <a name="output_arn"></a> [arn](#output\_arn)

Description: ARN of the S3 bucket (format: `arn:aws:s3:::<bucket-name>`). The canonical reference for IAM policy `Resource` blocks, bucket policy `Resource` blocks, replication source/destination, and SNS / SQS / Lambda notification configurations. Note S3 ARNs do NOT include account or region — bucket names are globally unique.

### <a name="output_bucket"></a> [bucket](#output\_bucket)

Description: Resolved S3 bucket name. When var.bucket\_prefix is used, AWS appends a 26-character random suffix and the final name is only known after apply — read it from this output.

### <a name="output_bucket_domain_name"></a> [bucket\_domain\_name](#output\_bucket\_domain\_name)

Description: Public DNS name of the bucket (format: `<bucket-name>.s3.amazonaws.com`). Use for path-style URLs in legacy clients. Prefer `bucket_regional_domain_name` for everything modern — it avoids a cross-region redirect.

### <a name="output_bucket_regional_domain_name"></a> [bucket\_regional\_domain\_name](#output\_bucket\_regional\_domain\_name)

Description: Region-qualified public DNS name of the bucket (format: `<bucket-name>.s3.<region>.amazonaws.com`). The recommended endpoint for application traffic — skips the cross-region redirect that `bucket_domain_name` triggers. Also the canonical origin domain when using S3 as a CloudFront origin (with Origin Access Control).

### <a name="output_encryption_algorithm"></a> [encryption\_algorithm](#output\_encryption\_algorithm)

Description: Effective server-side encryption algorithm (`aws:kms` when var.kms\_key\_arn is set, `AES256` otherwise). Useful for compliance assertions in test suites and for downstream consumers that need to know which encryption mode applies (e.g. cross-account copy operations have different IAM requirements for SSE-KMS vs SSE-S3).

### <a name="output_hosted_zone_id"></a> [hosted\_zone\_id](#output\_hosted\_zone\_id)

Description: Route 53 hosted zone id for the S3 endpoint in this bucket's region. The value consumers need when creating a Route 53 ALIAS record pointing at the bucket (for static website hosting or S3 transfer acceleration aliases). Not to be confused with the bucket's own ARN — this is AWS's published per-region hosted zone.

### <a name="output_id"></a> [id](#output\_id)

Description: S3 bucket id. For S3 buckets this is the same value as `bucket` (AWS uses the bucket name as its primary identifier). Use `arn` for cross-service references and IAM policy `Resource` blocks.

### <a name="output_kms_key_arn"></a> [kms\_key\_arn](#output\_kms\_key\_arn)

Description: Pass-through of var.kms\_key\_arn — the customer-managed KMS key ARN used for SSE-KMS, or null when the bucket is encrypted with SSE-S3 (AES256, AWS-managed). Use null-checks in consumers that branch on encryption mode.

### <a name="output_object_lock_enabled"></a> [object\_lock\_enabled](#output\_object\_lock\_enabled)

Description: Whether S3 Object Lock is enabled on the bucket. **Immutable after bucket creation** — the value reflects the flag set at bucket-creation time and cannot be changed by re-applying. Surfaced as an output for downstream consumers that need to know whether the bucket is WORM-compliant.

### <a name="output_region"></a> [region](#output\_region)

Description: AWS region the bucket lives in (e.g. `us-east-1`). Surfaced for downstream tooling that needs to construct region-aware endpoints, cross-region replication topology, or sigv4-signed requests.

### <a name="output_tags_all"></a> [tags\_all](#output\_tags\_all)

Description: Full tag set on the bucket, including any provider-level default tags inherited from the AWS provider's `default_tags` block. Use this output (not var.tags) when asserting the effective tag state, e.g. in org-level tag-policy compliance checks. None of the companion resources are taggable in the v5.x provider schema — only the bucket itself.

### <a name="output_versioning_status"></a> [versioning\_status](#output\_versioning\_status)

Description: Effective versioning status as configured by `aws_s3_bucket_versioning` (one of `Enabled`, `Suspended`, `Disabled`). Pass-through of var.versioning\_status — surfaced as an output so consumers can assert the state without re-reading the variable.

## Resources

The following resources are used by this module:

- [aws_s3_bucket.this](https://registry.terraform.io/providers/hashicorp/aws/5.100.0/docs/resources/s3_bucket) (resource)
- [aws_s3_bucket_object_lock_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/5.100.0/docs/resources/s3_bucket_object_lock_configuration) (resource)
- [aws_s3_bucket_ownership_controls.this](https://registry.terraform.io/providers/hashicorp/aws/5.100.0/docs/resources/s3_bucket_ownership_controls) (resource)
- [aws_s3_bucket_public_access_block.this](https://registry.terraform.io/providers/hashicorp/aws/5.100.0/docs/resources/s3_bucket_public_access_block) (resource)
- [aws_s3_bucket_server_side_encryption_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/5.100.0/docs/resources/s3_bucket_server_side_encryption_configuration) (resource)
- [aws_s3_bucket_versioning.this](https://registry.terraform.io/providers/hashicorp/aws/5.100.0/docs/resources/s3_bucket_versioning) (resource)

## Usage

> For more detailed examples navigate to `examples` folder of this repository.

Module was also published via Terraform Registry and can be used as a module from the registry.

```hcl
module "bucket" {
  source  = "wanted-cloud/s3-bucket/aws"
  version = "~> 0.1"

  bucket_prefix = "wanted-cloud-example-"

  tags = {
    Environment = "shared"
    Owner       = "platform-team"
  }
}
```

This module is intentionally a **single-bucket building block** — one
`aws_s3_bucket` per module instance, plus its five mandatory companion
resources (versioning, server-side encryption, public-access block,
ownership controls, and optionally object lock). The N-to-1 mapping
(declaring many buckets) lives at the root / composition layer: callers
`for_each` the module or stamp explicit named instances. The building
block stays pure, so dependency inversion is preserved.

The companion resources are bundled in because every production-grade S3
bucket needs them — leaving them out of the module would force every
caller to re-derive the same hygiene set, which is the wrong tradeoff for
a Tier-3 primitive. **Out of scope for v0.1**: lifecycle, logging, policy,
replication, CORS, website, accelerate, intelligent tiering, metrics,
analytics, inventory, and notification. Declare those as sibling resources
at the composition layer, or wait for v0.2 of this module.

All defaults are **CIS-aligned secure defaults** — versioning Enabled, all
four public-access-block flags true, BucketOwnerEnforced ownership (ACLs
disabled), SSE-S3 (AES256) encryption, Bucket Keys enabled, object lock
off (it is immutable post-creation and most workloads do not need it).

### Minimal — defaults-only bucket with bucket_prefix

```hcl
terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.100.0"
    }
  }
}

# Minimal example: an S3 bucket with CIS-aligned secure defaults out of the
# box. Versioning is Enabled, all four public-access-block flags are true,
# server-side encryption is SSE-S3 (AES-256, AWS-managed), ownership is
# BucketOwnerEnforced (ACLs disabled), object lock is off.
#
# `bucket_prefix` is used so AWS generates a globally-unique suffix — this
# example can be applied repeatedly without manual name coordination.
module "bucket" {
  source = "../.."

  bucket_prefix = "wanted-cloud-minimal-"

  tags = {
    Environment = "shared"
    Owner       = "platform-team"
    Purpose     = "minimal-example"
  }
}
```

### Production — named bucket with KMS encryption and Object Lock

```hcl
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
```

## Importing existing resources

When an S3 bucket already exists in the account (it predates Terraform
management, or was created via the console / a different tool), import
the bucket AND each of its companion resources before the first
`terraform apply`. The bucket and the five companions are separate
Terraform resources and must be imported separately, otherwise the first
plan will try to create duplicates of resources that already exist.

Import the bucket itself — the import key is the bucket NAME:

```bash
terraform import 'module.bucket.aws_s3_bucket.this' bucket-name-here
```

Import each companion resource (the import key for all of them is the
bucket name):

```bash
terraform import 'module.bucket.aws_s3_bucket_versioning.this' bucket-name-here
terraform import 'module.bucket.aws_s3_bucket_server_side_encryption_configuration.this' bucket-name-here
terraform import 'module.bucket.aws_s3_bucket_public_access_block.this' bucket-name-here
terraform import 'module.bucket.aws_s3_bucket_ownership_controls.this' bucket-name-here
```

Import the object-lock configuration only if `object_lock_enabled = true`
on the existing bucket — and note the `[0]` index because the resource
is declared with `count`:

```bash
terraform import 'module.bucket.aws_s3_bucket_object_lock_configuration.this[0]' bucket-name-here
```

After import, run `terraform plan` and reconcile any drift on every
bucket setting. Pay particular attention to `versioning_status`,
`object_ownership`, the four public-access-block flags, and the SSE
algorithm — pre-Terraform buckets commonly have one or more of these in
a non-default state.

## Gotchas

Read these before applying in any account that matters.

| # | Gotcha | Mitigation |
|---|---|---|
| 1 | **`object_lock_enabled` is IMMUTABLE after bucket creation** — the flag lives on the parent `aws_s3_bucket` resource and AWS does not expose an API to toggle it post-creation. Once a bucket is created without object lock, you cannot retrofit it; once created with it, you cannot remove it. | Decide at design time whether the bucket needs Object Lock. If unsure, leave it off (the default) — adding Object Lock later requires creating a new bucket and copying every object across, which is rarely acceptable in production. |
| 2 | **`force_destroy = true` is destructive — bypasses object retention partially and deletes every object** — the flag tells Terraform to delete every object in the bucket before deleting the bucket itself. For GOVERNANCE-locked objects, the caller must also have `s3:BypassGovernanceRetention`. COMPLIANCE-locked objects still cannot be deleted before their retention date even with `force_destroy = true`. Never enable in production. | Leave `force_destroy = false` (the default) in production. Flip to `true` only in ephemeral / sandbox / test environments where the blast radius is understood. The conflict error you get with the default is a feature, not a bug. |
| 3 | **`bucket` and `bucket_prefix` are mutually exclusive** — exactly one must be set. The module enforces this with a cross-variable validator at plan time so the error surfaces before `terraform apply` instead of as a confusing AWS API rejection. | Pick `bucket` for stable, human-readable bucket names; pick `bucket_prefix` when the bucket is one of N parallel instances that need a guaranteed-unique name (the `for_each` composition pattern). Never set both. |
| 4 | **Object Lock requires versioning** — `object_lock_enabled = true` requires `versioning_status = "Enabled"`. The S3 API rejects an object-lock configuration on a non-versioned bucket; the module enforces this at plan time via a cross-variable validator on `versioning_status` AND orders the `aws_s3_bucket_object_lock_configuration` resource after `aws_s3_bucket_versioning` via `depends_on`. | Leave both at the module defaults (`versioning_status = "Enabled"`, `object_lock_enabled = false`) unless you explicitly need WORM semantics. If you turn on object lock, do NOT also set `versioning_status = "Suspended"` or `"Disabled"` — the plan-time validator will reject it. |
| 5 | **S3 bucket names are globally unique across all AWS accounts** — not just unique within your account, not just unique within your region. If somebody else (anywhere on Earth) already owns `my-bucket`, your apply fails with a `BucketAlreadyExists` error that is sometimes misreported as `AccessDenied`. | Namespace bucket names aggressively (`<org>-<env>-<purpose>-<region>` is a common pattern) and prefer `bucket_prefix` for one-of-many buckets. The module's conservative name regex catches obvious local mistakes but cannot predict global collisions — that surfaces only at apply time. |
| 6 | **BucketOwnerEnforced disables ACLs entirely** — the module default. This is the AWS-recommended modern posture and the secure choice, but it is **incompatible with legacy ACL-based access patterns**. Notable examples: CloudTrail multi-region trail log delivery, ELB / ALB access logs, and S3 server access logs all historically wrote objects with the `bucket-owner-full-control` ACL. Modern equivalents use bucket policies instead. | If you need legacy log delivery, prefer the bucket-policy-based replacement documented by each AWS service (e.g. ELB now supports a policy-based pattern that works with BucketOwnerEnforced). If you absolutely must keep the ACL-based flow, set `object_ownership = "BucketOwnerPreferred"` — but treat that as a deliberate, audited exception. |
| 7 | **`versioning_mfa_delete = "Enabled"` requires the root account's MFA token** — every delete, every version change, AND every Terraform-driven flip of the versioning config itself requires a root-MFA token passed through the AWS provider. Almost always operationally infeasible — root credentials should not be in CI. | Leave `versioning_mfa_delete = "Disabled"` (the default). If you need delete-protection guarantees, use Object Lock instead — it gives you immutability without requiring root credentials in your automation. |
| 8 | **SSE-S3 vs SSE-KMS cost tradeoff** — switching from the default SSE-S3 (AES256, AWS-managed, free) to SSE-KMS (customer-managed CMK) adds approximately $0.30 per 10,000 S3 requests in KMS API charges. For request-heavy workloads (think static asset hosting, log shipping) the bill swings noticeably. `bucket_key_enabled = true` (the module default) mitigates this by ~90% via short-lived bucket-scoped data keys. | Only switch to SSE-KMS when you have a concrete need: per-object key auditability, key rotation under your control, or cross-account encryption boundaries. Leave `bucket_key_enabled = true`. For most "I want encryption" use cases the SSE-S3 default already satisfies the requirement at zero cost. |
| 9 | **Renaming the bucket forces replacement** — `bucket` is a ForceNew field. Replacement destroys the old bucket (including every object in it if `force_destroy = true`, or fails if any objects remain otherwise) and creates the new one. Any hardcoded ARN references, CloudFront origins, IAM policy `Resource` blocks, replication configurations, and downstream consumers will break silently. | Treat `bucket` as immutable in practice. For stable identity across name changes, use `bucket_prefix` from day one and reference the bucket only through the `bucket` / `arn` outputs of this module. Never edit `var.bucket` in place on a production bucket. |
| 10 | **`mode = "COMPLIANCE"` object lock cannot be shortened or removed by anyone** — not even AWS root, not even with a support case. Once an object is written with a COMPLIANCE retention period, it is genuinely immutable for that period. This is by design (regulatory WORM compliance) but is also a foot-cannon if you set it up wrong. | Default `object_lock_default_retention_mode = "GOVERNANCE"` in non-production — GOVERNANCE allows users with `s3:BypassGovernanceRetention` to override the lock for legitimate operational reasons. Use COMPLIANCE only when you have a documented regulatory requirement and a deliberate review process. Pilot with a 1-day retention in a test bucket before committing to 7-year retention in production. |
| 11 | **This module deliberately does NOT manage lifecycle, logging, policy, replication, CORS, or website config in v0.1** — those are sibling responsibilities. Adding them inside this module would balloon its surface area and conflict with the dependency-inversion principle (one resource per primitive). | Declare lifecycle, logging, policy, replication, CORS, website, accelerate, intelligent-tiering, metrics, analytics, inventory, and notification as separate `aws_s3_bucket_*` resources at the composition layer, referencing this module's `bucket` output for the `bucket` argument. A v0.2 of this module may bundle one or two of those if they prove to be universal — for now they are explicitly out of scope. |

## Contributing

_Contributions are welcomed and must follow [Code of Conduct](https://github.com/wanted-cloud/.github?tab=coc-ov-file) and common [Contributions guidelines](https://github.com/wanted-cloud/.github/blob/main/docs/CONTRIBUTING.md)._

> If you'd like to report security issue please follow [security guidelines](https://github.com/wanted-cloud/.github?tab=security-ov-file).
---
<sup><sub>_2025 &copy; All rights reserved - WANTED.solutions s.r.o._</sub></sup>
<!-- END_TF_DOCS -->