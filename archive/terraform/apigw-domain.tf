# Copyright (C) 2018-2023 Mark McIntyre

# domain name to be used by APIs 
resource "aws_api_gateway_domain_name" "apigwdomain" {
  certificate_arn = aws_acm_certificate_validation.apicert.certificate_arn
  domain_name     = aws_acm_certificate.apicert.domain_name
  provider        = aws.eu-west-1-prov
  #endpoint_configuration  { types = ["REGIONAL"]  }
}


# DNS entry for the api domain
resource "aws_route53_record" "apidnsentry" {
  name       = aws_api_gateway_domain_name.apigwdomain.domain_name
  type       = "A"
  zone_id    = aws_route53_zone.ukmeteors.id
  depends_on = [aws_api_gateway_domain_name.apigwdomain]

  alias {
    evaluate_target_health = true
    name                   = aws_api_gateway_domain_name.apigwdomain.cloudfront_domain_name
    zone_id                = aws_api_gateway_domain_name.apigwdomain.cloudfront_zone_id
  }
}


# apis managed by SAM need to be delared as data sources
data "aws_api_gateway_rest_api" "fetchECSVapi" {
  name     = "fetchECSV"
  provider = aws.eu-west-1-prov
}

data "aws_api_gateway_rest_api" "camDetailsapi" {
  name     = "camDetails"
  provider = aws.eu-west-1-prov
}

data "aws_api_gateway_rest_api" "matchpickleapi" {
  name     = "matchPickleApi"
  provider = aws.eu-west-1-prov
}

data "aws_api_gateway_rest_api" "matchdataapi" {
  name     = "matchDataApi"
  provider = aws.eu-west-1-prov
}

data "aws_api_gateway_rest_api" "liveimagesapi" {
  name     = "getLiveImages"
  provider = aws.eu-west-1-prov
}

data "aws_api_gateway_rest_api" "fbdataapi" {
  name     = "getFireballFiles"
  provider = aws.eu-west-1-prov
}

data "aws_api_gateway_rest_api" "searchapi" {
  name     = "searchArchive"
  provider = aws.eu-west-1-prov
}

resource "aws_api_gateway_base_path_mapping" "ecsvapi" {
  api_id      = data.aws_api_gateway_rest_api.fetchECSVapi.id
  stage_name  = "Prod"
  domain_name = aws_api_gateway_domain_name.apigwdomain.domain_name
  base_path   = "getecsv"
  provider    = aws.eu-west-1-prov
}

resource "aws_api_gateway_base_path_mapping" "camdetapi" {
  api_id      = data.aws_api_gateway_rest_api.camDetailsapi.id
  stage_name  = "Prod"
  domain_name = aws_api_gateway_domain_name.apigwdomain.domain_name
  base_path   = "camdetails"
  provider    = aws.eu-west-1-prov
}

resource "aws_api_gateway_base_path_mapping" "matchdataapi" {
  api_id      = data.aws_api_gateway_rest_api.matchdataapi.id
  stage_name  = "Prod"
  domain_name = aws_api_gateway_domain_name.apigwdomain.domain_name
  base_path   = "matches"
  provider    = aws.eu-west-1-prov
}

resource "aws_api_gateway_base_path_mapping" "pickleapi" {
  api_id      = data.aws_api_gateway_rest_api.matchpickleapi.id
  stage_name  = "Prod"
  domain_name = aws_api_gateway_domain_name.apigwdomain.domain_name
  base_path   = "pickle"
  provider    = aws.eu-west-1-prov
}

resource "aws_api_gateway_base_path_mapping" "liveimgapi" {
  api_id      = data.aws_api_gateway_rest_api.liveimagesapi.id
  stage_name  = "Prod"
  domain_name = aws_api_gateway_domain_name.apigwdomain.domain_name
  base_path   = "liveimages"
  provider    = aws.eu-west-1-prov
}

resource "aws_api_gateway_base_path_mapping" "fbdataapi" {
  api_id      = data.aws_api_gateway_rest_api.fbdataapi.id
  stage_name  = "Prod"
  domain_name = aws_api_gateway_domain_name.apigwdomain.domain_name
  base_path   = "fireballfiles"
  provider    = aws.eu-west-1-prov
}

resource "aws_api_gateway_base_path_mapping" "searchapi" {
  api_id      = data.aws_api_gateway_rest_api.searchapi.id
  stage_name  = "Prod"
  domain_name = aws_api_gateway_domain_name.apigwdomain.domain_name
  base_path   = "detections"
  provider    = aws.eu-west-1-prov
}

#####################################################
# API security, keys etc
#####################################################
resource "aws_api_gateway_api_key" "fbupload_apikey" {
  name     = "fbupload_mjmm"
  description       = "key for mark mcintyre"
  provider = aws.eu-west-1-prov
}

resource "aws_api_gateway_api_key" "apikey_jamieshepherd" {
  name     = "fbupload_bookb"
  description       = "key for jamie shepherd"
  provider = aws.eu-west-1-prov
}

resource "aws_api_gateway_api_key" "apikey_mikegerman" {
  name     = "apikey-mikegerman"
  description       = "key for mike german"
  provider = aws.eu-west-1-prov
}

resource "aws_api_gateway_api_key" "apikey_kevinmorgan" {
  name     = "apikey-kevinmorgan"
  description       = "key for kevin morgan"
  provider = aws.eu-west-1-prov
}

resource "aws_api_gateway_usage_plan" "basic_plan" {
  name         = "BasicUsage"
  description  = "Basic usage of most APIs"
  provider = aws.eu-west-1-prov

  api_stages {
    api_id = data.aws_api_gateway_rest_api.matchpickleapi.id
    stage  = "Prod"
  }

  api_stages {
    api_id = data.aws_api_gateway_rest_api.fetchECSVapi.id
    stage  = "Prod"
  }

  api_stages {
    api_id = data.aws_api_gateway_rest_api.matchdataapi.id
    stage  = "Prod"
  }

  api_stages {
    api_id = data.aws_api_gateway_rest_api.camDetailsapi.id
    stage  = "Prod"
  }

  api_stages {
    api_id = data.aws_api_gateway_rest_api.fbdataapi.id
    stage  = "Prod"
  }

  quota_settings {
    limit  = 500
    offset = 0
    period = "DAY"
  }

  throttle_settings {
    burst_limit = 10
    rate_limit  = 10
  }

}

resource "aws_api_gateway_usage_plan_key" "BasicUsage" {
  key_id        = aws_api_gateway_api_key.fbupload_apikey.id
  key_type      = "API_KEY"
  usage_plan_id = aws_api_gateway_usage_plan.basic_plan.id
  provider = aws.eu-west-1-prov
}

resource "aws_api_gateway_usage_plan_key" "BasicUsage_bb" {
  key_id        = aws_api_gateway_api_key.apikey_jamieshepherd.id
  key_type      = "API_KEY"
  usage_plan_id = aws_api_gateway_usage_plan.basic_plan.id
  provider = aws.eu-west-1-prov
}

resource "aws_api_gateway_usage_plan_key" "BasicUsage_mg" {
  key_id        = aws_api_gateway_api_key.apikey_mikegerman.id
  key_type      = "API_KEY"
  usage_plan_id = aws_api_gateway_usage_plan.basic_plan.id
  provider = aws.eu-west-1-prov
}

resource "aws_api_gateway_usage_plan_key" "BasicUsage_km" {
  key_id        = aws_api_gateway_api_key.apikey_kevinmorgan.id
  key_type      = "API_KEY"
  usage_plan_id = aws_api_gateway_usage_plan.basic_plan.id
  provider = aws.eu-west-1-prov
}
