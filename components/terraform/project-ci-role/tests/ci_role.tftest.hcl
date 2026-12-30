# Offline: aws_iam_policy_document renders locally, everything else is mocked.
mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
  mock_data "aws_iam_openid_connect_provider" {
    defaults = { arn = "arn:aws:iam::111111111111:oidc-provider/token.actions.githubusercontent.com" }
  }
}

variables {
  stage           = "workloads"
  aws_region      = "us-east-1"
  account_id      = "111111111111"
  project         = "example"
  role_name       = "example"
  github_subjects = ["repo:example/example:pull_request"]

  inline_policies = {
    example = [
      {
        actions    = ["iam:PassRole"]
        resources  = ["arn:aws:iam::111111111111:role/example"]
        conditions = [{ test = "StringEquals", variable = "iam:PassedToService", values = ["ec2.amazonaws.com"] }]
      },
      { actions = ["ec2:DescribeVpcs"], resources = ["*"] },
      { effect = "Deny", actions = ["ec2:DeleteVpc"], resources = ["*"] },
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

run "rejects_a_wildcard_subject" {
  command = plan

  variables {
    github_subjects = ["repo:example/example:*"]
  }

  expect_failures = [var.github_subjects]
}

run "a_statement_allows_unless_it_says_deny" {
  command = plan

  assert {
    condition     = join(",", data.aws_iam_policy_document.inline["example"].statement[*].effect) == "Allow,Allow,Deny"
    error_message = "A Deny that renders as Allow grants what it was written to block."
  }
}

run "rejects_an_unknown_effect" {
  command = plan

  variables {
    inline_policies = { example = [{ effect = "deny", actions = ["ec2:DeleteVpc"], resources = ["*"] }] }
  }

  expect_failures = [var.inline_policies]
}
