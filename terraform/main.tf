terraform {
  required_providers {
    aws     = { source = "hashicorp/aws", version = "~> 5.0" }
    archive = { source = "hashicorp/archive", version = "~> 2.0" }
  }
}

provider "aws" {
  region                      = "us-east-1"
  access_key                  = "test" # credencial ficticia do LocalStack
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  s3_use_path_style           = true
  endpoints {
    s3         = "http://localhost:4566"
    firehose   = "http://localhost:4566"
    lambda     = "http://localhost:4566"
    dynamodb   = "http://localhost:4566"
    sns        = "http://localhost:4566"
    iam        = "http://localhost:4566"
    sts        = "http://localhost:4566"
    logs       = "http://localhost:4566"
    cloudwatch = "http://localhost:4566"
  }
}

variable "bpm_max" {
  type    = number
  default = 120
}

# ---------- pipeline fria ----------
resource "aws_s3_bucket" "buffer" {
  bucket        = "clinsense-firehose"
  force_destroy = true
}

resource "aws_iam_role" "firehose" {
  name = "clinsense-firehose"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = "sts:AssumeRole", Principal = { Service = "firehose.amazonaws.com" } }]
  })
}

resource "aws_iam_role_policy" "firehose" {
  role = aws_iam_role.firehose.id
  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = ["s3:PutObject"], Resource = "${aws_s3_bucket.buffer.arn}/*" }]
  })
}

resource "aws_kinesis_firehose_delivery_stream" "telemetria" {
  name        = "clinsense-telemetria"
  destination = "extended_s3"
  extended_s3_configuration {
    role_arn           = aws_iam_role.firehose.arn
    bucket_arn         = aws_s3_bucket.buffer.arn
    buffering_size     = 1
    buffering_interval = 60
  }
}

# ---------- pipeline quente ----------
resource "aws_dynamodb_table" "tabelas" {
  for_each     = toset(["clinsense_quente", "clinsense_alertas"])
  name         = each.key
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "patient_id"
  range_key    = "ts"
  attribute {
    name = "patient_id"
    type = "S"
  }
  attribute {
    name = "ts"
    type = "S"
  }
  ttl {
    attribute_name = "expira_em"
    enabled        = true
  }
}

resource "aws_sns_topic" "alertas" {
  name = "clinsense-alertas"
}

resource "aws_iam_role" "lambda" {
  name = "clinsense-detector"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = "sts:AssumeRole", Principal = { Service = "lambda.amazonaws.com" } }]
  })
}

resource "aws_iam_role_policy" "lambda" {
  role = aws_iam_role.lambda.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = "dynamodb:PutItem", Resource = [for t in aws_dynamodb_table.tabelas : t.arn] },
      { Effect = "Allow", Action = "sns:Publish", Resource = aws_sns_topic.alertas.arn },
      { Effect = "Allow", Action = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"], Resource = "*" }
    ]
  })
}

data "archive_file" "detector" {
  type        = "zip"
  source_file = "${path.module}/../lambda/detector.py"
  output_path = "${path.module}/detector.zip"
}

resource "aws_lambda_function" "detector" {
  function_name    = "clinsense_detector"
  runtime          = "python3.12"
  handler          = "detector.handler"
  role             = aws_iam_role.lambda.arn
  filename         = data.archive_file.detector.output_path
  source_code_hash = data.archive_file.detector.output_base64sha256
  timeout          = 20
  environment {
    variables = {
      BPM_MAX   = var.bpm_max
      BPM_MIN   = 50
      SPO2_MIN  = 92
      TOPIC_ARN = aws_sns_topic.alertas.arn
    }
  }
}
