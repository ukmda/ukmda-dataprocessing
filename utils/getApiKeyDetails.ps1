# Copyright (C) 2018-2023 Mark McIntyre
#
# powershell script to get key details given a key name

$kn = $args[0]
(aws apigateway get-api-keys --region eu-west-1 --include-values | convertfrom-json).items | Where-Object {$_.name -eq "$kn"}
