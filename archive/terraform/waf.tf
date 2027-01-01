# Terraform to manage the Cloudfront WAF 
# Copyright (c) Mark McIntyre, 2026


resource "aws_wafv2_web_acl" "cf_waf" {
  name        = "CreatedByCloudFront-287aa3a2"
  description = "Rules to protect the archive against AI abuse / scraping"
  scope       = "CLOUDFRONT"
  provider    = aws.us-east-1-prov
  lifecycle { ignore_changes = [rule] }

  default_action {
    allow {}
  }

  tags = {
    billingtag = "ukmda"
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "CreatedByCloudFront-287aa3a2"
    sampled_requests_enabled   = true
  }
}
#########################################################
# rule to block countries
resource "aws_wafv2_web_acl_rule" "block_countries" {
  name        = "block-countries"
  priority    = 0
  web_acl_arn = aws_wafv2_web_acl.cf_waf.arn
  provider    = aws.us-east-1-prov

  action {
    block {}
  }

  statement {
    geo_match_statement {
      country_codes = [
        "US",
        "HK",
        "CN",
        "PK",
        "BD",
        "BR",
        "SG",
        "SC"
      ]
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = false
    metric_name                = "block-countries"
    sampled_requests_enabled   = false
  }
}

#########################################################
# rate-limiting rule to slow down scrapers and bots
resource "aws_wafv2_web_acl_rule" "rate_based_block" {
  name        = "rate_limiting_block"
  priority    = 1
  web_acl_arn = aws_wafv2_web_acl.cf_waf.arn
  provider    = aws.us-east-1-prov

  action {
    block {}
  }

  statement {
    rate_based_statement {
      aggregate_key_type    = "IP"
      evaluation_window_sec = 300
      limit                 = 500
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = false
    metric_name                = "Rate_Based_Block"
    sampled_requests_enabled   = false
  }
}

#########################################################
# AWS-created rules
resource "aws_wafv2_web_acl_rule" "managed_Rules_reputation_ruleset" {
  name        = "AWS-AWSManagedRulesAmazonIpReputationList"
  priority    = 2
  web_acl_arn = aws_wafv2_web_acl.cf_waf.arn
  provider    = aws.us-east-1-prov

  override_action {
    none {}
  }

  statement {
    managed_rule_group_statement {
      name        = "AWSManagedRulesAmazonIpReputationList"
      vendor_name = "AWS"
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "AWS-AWSManagedRulesAmazonIpReputationList"
    sampled_requests_enabled   = true
  }
}

#########################################################
# AWS-created rules
resource "aws_wafv2_web_acl_rule" "managed_Rules_common_ruleset" {
  name        = "AWS-AWSManagedRulesCommonRuleSet"
  priority    = 3
  web_acl_arn = aws_wafv2_web_acl.cf_waf.arn
  provider    = aws.us-east-1-prov

  override_action {
    none {}
  }

  statement {
    managed_rule_group_statement {
      name        = "AWSManagedRulesCommonRuleSet"
      vendor_name = "AWS"
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "AWS-AWSManagedRulesCommonRuleSet"
    sampled_requests_enabled   = true
  }
}
