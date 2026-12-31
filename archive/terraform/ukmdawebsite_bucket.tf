# Copyright (C) 2018-2023 Mark McIntyre
resource "aws_s3_bucket" "archsite" {
  bucket        = var.websitebucket
  force_destroy = false
  tags = {
    "billingtag" = "ukmda"
    "ukmdatype"  = "website"
  }
}

resource "aws_s3_bucket_policy" "archsite_bp" {
  bucket = var.websitebucket
  policy = jsonencode(
    {
      "Version" : "2012-10-17",
      "Statement" : [
        {
          "Sid" : "4",
          "Effect" : "Allow",
          "Principal" : {
            "AWS" : "arn:aws:iam::${data.aws_caller_identity.current.account_id}:user/MarkMcIntyreUKM"
          },
          "Action" : [
            "s3:Put*",
            "s3:ListBucket",
            "s3:Get*",
            "s3:Delete*"
          ],
          "Resource" : [
            "${aws_s3_bucket.archsite.arn}/*",
            "${aws_s3_bucket.archsite.arn}"
          ]
        },
        {
          Action = "s3:GetObject"
          Condition = {
            StringEquals = {
              #"AWS:SourceArn" = "arn:aws:cloudfront::${data.aws_caller_identity.current.account_id}:distribution/E31P70CMJTM7HO"
              "AWS:SourceArn" = "${aws_cloudfront_distribution.arch_distribution.arn}"
            }
          }
          Effect = "Allow"
          Principal = {
            Service = "cloudfront.amazonaws.com"
          }
          Resource = "${aws_s3_bucket.archsite.arn}/*"
          Sid      = "AllowCloudFrontServicePrincipal1"
        }
      ]
    }
  )
}

resource "aws_s3_bucket_ownership_controls" "ukmdaarch_objownrule" {
  bucket = aws_s3_bucket.archsite.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_logging" "ukmdawebsitelogs" {
  bucket = aws_s3_bucket.archsite.id

  target_bucket = aws_s3_bucket.logbucket.id
  target_prefix = "website/"
}


resource "aws_s3_bucket_lifecycle_configuration" "archsitelcp" {
  bucket                                 = aws_s3_bucket.archsite.id
  transition_default_minimum_object_size = "varies_by_storage_class"
  rule {
    status = "Enabled"
    id     = "purge old versions"
    noncurrent_version_expiration {
      noncurrent_days = 30
    }
    filter {}
  }
  rule {
    status = "Enabled"
    id     = "Transition reports to IA"
    filter {
      prefix = "reports/"
    }

    transition {
      days          = 45
      storage_class = "STANDARD_IA"
    }
  }
  rule {
    status = "Enabled"
    id     = "Transition images to IA"
    filter {
      prefix = "img/"
    }

    transition {
      days          = 45
      storage_class = "STANDARD_IA"
    }
  }
  rule {
    status = "Enabled"
    id     = "Transition CSVs to IA"
    filter {
      prefix = "browse/"
    }

    transition {
      days          = 45
      storage_class = "STANDARD_IA"
    }
  }
}

output "bucketid" { value = aws_s3_bucket.archsite.id }
