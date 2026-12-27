# Offline: aws_iam_policy_document renders locally, everything else is mocked.
mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
}

variables {
  stage      = "workloads"
  aws_region = "us-east-1"
  account_id = "111111111111"
  project    = "example"
  role_name  = "example"

  trusted_service = "lambda.amazonaws.com"

  inline_policies = {
    example = [
      {
        actions    = ["iam:PassRole"]
        resources  = ["arn:aws:iam::111111111111:role/example"]
        conditions = [{ test = "StringEquals", variable = "iam:PassedToService", values = ["ec2.amazonaws.com"] }]
      },
      { actions = ["ec2:DescribeVpcs"], resources = ["*"] },
    ]
  }
}

run "a_condition_is_optional_and_reaches_the_policy" {
  command = plan

  assert {
    condition     = one(data.aws_iam_policy_document.inline["example"].statement[0].condition).variable == "iam:PassedToService"
    error_message = "The condition must reach the policy, or the grant is wider than reviewed."
  }

  assert {
    condition     = length(data.aws_iam_policy_document.inline["example"].statement[1].condition) == 0
    error_message = "A statement without conditions must stay valid."
  }
}

run "only_the_named_service_can_assume_it" {
  command = plan

  assert {
    condition     = one(one(data.aws_iam_policy_document.trust.statement).principals).identifiers == toset(["lambda.amazonaws.com"])
    error_message = "Only the named service may assume the role."
  }
}

run "rejects_an_account_as_the_service" {
  command = plan

  variables {
    trusted_service = "arn:aws:iam::111111111111:root"
  }

  expect_failures = [var.trusted_service]
}
