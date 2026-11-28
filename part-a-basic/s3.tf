# Dedicated bucket for this assignment's application bundles only.
# Only the two zips built by scripts/build-bundles.ps1 are uploaded.

resource "aws_s3_bucket" "bundle" {
  bucket_prefix = "m7-parta-bundle-"
  force_destroy = var.bundle_bucket_force_destroy # default true: the bucket only holds re-buildable zips

  tags = { Name = "${var.name_prefix}-bundle" }
}

resource "aws_s3_bucket_public_access_block" "bundle" {
  bucket                  = aws_s3_bucket.bundle.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "bundle" {
  bucket = aws_s3_bucket.bundle.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "bundle" {
  bucket = aws_s3_bucket.bundle.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

data "aws_iam_policy_document" "bundle_tls_only" {
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      aws_s3_bucket.bundle.arn,
      "${aws_s3_bucket.bundle.arn}/*",
    ]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "bundle" {
  bucket = aws_s3_bucket.bundle.id
  policy = data.aws_iam_policy_document.bundle_tls_only.json

  depends_on = [aws_s3_bucket_public_access_block.bundle]
}

# "source" uploads the file from disk; the contents are not stored in Terraform state.
resource "aws_s3_object" "backend" {
  bucket       = aws_s3_bucket.bundle.id
  key          = "backend-bundle.zip"
  content_type = "application/zip"
  source       = "${path.module}/${var.bundle_dir}/backend-bundle.zip"
  source_hash  = filemd5("${path.module}/${var.bundle_dir}/backend-bundle.zip")
}

resource "aws_s3_object" "frontend" {
  bucket       = aws_s3_bucket.bundle.id
  key          = "frontend-bundle.zip"
  content_type = "application/zip"
  source       = "${path.module}/${var.bundle_dir}/frontend-bundle.zip"
  source_hash  = filemd5("${path.module}/${var.bundle_dir}/frontend-bundle.zip")
}
