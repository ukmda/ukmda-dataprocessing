locals {
  origin_id = "S3-cf-templates-rvcg0s5ddz85-eu-west-2"
}

resource "aws_cloudfront_distribution" "arch_distribution" {
  origin {
    connection_attempts = 3
    connection_timeout  = 10
    domain_name         = "ukmda-website.s3.eu-west-2.amazonaws.com" #aws_s3_bucket.archsite.bucket_domain_name
    origin_id           = local.origin_id
    origin_access_control_id    = aws_cloudfront_origin_access_control.archsite_oac.id
  }
  web_acl_id          = "arn:aws:wafv2:us-east-1:183798037734:global/webacl/CreatedByCloudFront-287aa3a2/a2ec3785-95e6-440d-a0db-bc3131485014"
  aliases             = [var.archalias, var.mainalias]
  comment             = "ukmeteors data website"
  default_root_object = "index.html"
  is_ipv6_enabled     = true
  enabled             = true
  restrictions {
    geo_restriction {
      restriction_type = "none"
      locations        = []
    }
  }
  default_cache_behavior {
    # Using the CachingDisabled managed policy ID:
    cache_policy_id = "4135ea2d-6df8-44a3-9df3-4b5a84be39ad"
    compress        = true
    allowed_methods = [
      "GET",
      "DELETE",
      "OPTIONS",
      "PATCH",
      "POST",
      "PUT",
    "HEAD"]
    target_origin_id       = local.origin_id
    viewer_protocol_policy = "redirect-to-https"
    cached_methods         = ["GET", "HEAD"]
  }
  viewer_certificate {
    acm_certificate_arn            = aws_acm_certificate.ukmeteorscert.arn
    cloudfront_default_certificate = false
    minimum_protocol_version       = "TLSv1.2_2021"
    ssl_support_method             = "sni-only"
  }
  logging_config {
    bucket          = aws_s3_bucket.logbucket.bucket_domain_name
    include_cookies = false
    prefix          = "cdn"
  }
  tags = {
    "billingtag" = "ukmda"
  }
}

resource "aws_cloudfront_origin_access_control" "archsite_oac" {
  name                              = "oac-S3-cf-templates-rvcg0s5ddz85-eu-west-2-mxsuos71f76"
  description                       = "Created by CloudFront"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_route53_record" "archivednsentry" {
  name    = var.archalias
  type    = "A"
  zone_id = aws_route53_zone.ukmeteors.id
  depends_on = [aws_cloudfront_distribution.arch_distribution]
  
  alias {
    evaluate_target_health = true
    name                   = aws_cloudfront_distribution.arch_distribution.domain_name
    zone_id                = aws_cloudfront_distribution.arch_distribution.hosted_zone_id
  }
}

resource "aws_route53_record" "maindnsentry" {
  name    = var.mainalias
  type    = "A"
  zone_id = aws_route53_zone.ukmeteors.id
  
  alias {
    evaluate_target_health = true
    name                   = aws_cloudfront_distribution.arch_distribution.domain_name
    zone_id                = aws_cloudfront_distribution.arch_distribution.hosted_zone_id
  }
}

#output "cfdistro_url" {
#  value = aws_cloudfront_distribution.arch_distribution.domain_name
#}

#output "cfoaid_name" {
#  value = aws_cloudfront_origin_access_identity.archsite_oaid.iam_arn
#}
