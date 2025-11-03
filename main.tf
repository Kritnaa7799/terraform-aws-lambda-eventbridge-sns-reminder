# Configure the AWS Provider
provider "aws" {
  region = "us-west-1"
}
# IAM role for Lambda execution
data "aws_iam_policy_document" "assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "example" {
  name               = "lambda_execution_role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role_policy" "test_policy" {
  name = "test_policy"
  role = aws_iam_role.example.id

  # Terraform's "jsonencode" function converts a
  # Terraform expression result to valid JSON syntax.
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "SNS:Subscribe",
      	  "SNS:SetTopicAttributes",
          "SNS:RemovePermission",
          "SNS:Receive",
          "SNS:Publish",
          "SNS:ListSubscriptionsByTopic",
          "SNS:GetTopicAttributes",
          "SNS:DeleteTopic",
          "SNS:AddPermission",
        ]
        Effect   = "Allow"
        Resource = aws_sns_topic.user_updates.arn
      },
    ]
  })
}


# Package the Lambda function code
data "archive_file" "example" {
  type        = "zip"
  source_file = "app.py"
  output_path = "function.zip"
}

# Lambda function
resource "aws_lambda_function" "example" {
  filename         = data.archive_file.example.output_path
  function_name    = "reminder_lambda_function"
  role             = aws_iam_role.example.arn
  handler          = "app.lambda_handler"
  kms_key_arn 	   = null
  runtime = "python3.12"

  environment {
    variables = {
      SNS_TOPIC_ARN = aws_sns_topic.user_updates.arn
    }
  }

  tags = {
    Environment = "production"
    Application = "example"
  }
}
resource "aws_sns_topic" "user_updates" {
  name = "user-updates-topic"
}
resource "aws_sns_topic_subscription" "user_updates_sqs_target" {
  topic_arn = aws_sns_topic.user_updates.arn
  protocol  = "sms"
  endpoint  = "+14374490058"
}
#############################################
resource "aws_cloudwatch_event_rule" "daily_trigger" {
  name                = "daily-reminder-trigger"
  description         = "Triggers Lambda every day at 2:30pm Toronto (currently 18:30 UTC)"
  schedule_expression = "cron(30 18 * * ? *)"  # 18:30 UTC
}


resource "aws_cloudwatch_event_target" "lambda_target" {
  rule      = aws_cloudwatch_event_rule.daily_trigger.name
  target_id = "lambda"
  arn       = aws_lambda_function.example.arn
}

# Allow EventBridge to invoke Lambda
resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.example.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.daily_trigger.arn
}
