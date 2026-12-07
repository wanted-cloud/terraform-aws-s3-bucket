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
