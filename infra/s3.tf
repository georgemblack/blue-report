resource "aws_s3_bucket" "terraform" {
  bucket = "blue-report-terraform"
}

# v1's saved events (events/), kept until they're backfilled into the
# engine's bucket (see docs/backfill.md). Nothing writes here any more.
resource "aws_s3_bucket" "assets" {
  bucket = "blue-report-assets"
}

resource "aws_s3_bucket_ownership_controls" "assets" {
  bucket = aws_s3_bucket.assets.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_policy" "assets" {
  bucket = aws_s3_bucket.assets.id
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid       = "DenyInsecureConnections",
        Effect    = "Deny",
        Principal = "*",
        Action    = ["s3:*"],
        Resource  = "${aws_s3_bucket.assets.arn}/*",
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      },
      {
        Sid       = "DenyUnencryptedObjectUploads",
        Effect    = "Deny",
        Principal = "*",
        Action    = "s3:PutObject",
        Resource  = "${aws_s3_bucket.assets.arn}/*",
        Condition = {
          StringNotEquals = {
            "s3:x-amz-server-side-encryption" = "AES256"
          }
        }
      }
    ]
  })
}

# Objects are only read for 24 hours after they are created.
# Transition objects to Glacier IR after 7 days.
resource "aws_s3_bucket_lifecycle_configuration" "assets" {
  bucket = aws_s3_bucket.assets.id

  rule {
    id = "ArchiveObjects"

    filter {
      prefix = "events/"
    }

    transition {
      days          = 30
      storage_class = "GLACIER_IR"
    }

    status = "Enabled"
  }

  rule {
    id = "IntelligentTieringDefault"

    filter {
      prefix = "events/"
    }

    transition {
      days          = 0
      storage_class = "INTELLIGENT_TIERING"
    }

    status = "Enabled"
  }

}

