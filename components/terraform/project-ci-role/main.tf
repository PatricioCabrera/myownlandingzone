# One project's CI role: assumed by that repository's GitHub workflows only, with
# exactly the permissions its Terraform needs. One instance per project in the
# stack; the permissions are configuration, so a grant is a reviewed YAML change.
#
# Applied by a person, never by CI: a pipeline that edits its own role can grant
# itself anything.

locals {
  issuer = "token.actions.githubusercontent.com"
}

# Owned by ci-identity. Read, not referenced, so the two components stay separate.
data "aws_iam_openid_connect_provider" "github" {
  url = "https://${local.issuer}"
}

# Every GitHub repository shares one issuer, so the sub condition is the whole
# security boundary. Exact matches only: no wildcards.
data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.issuer}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.issuer}:sub"
      values   = var.github_subjects
    }
  }
}

resource "aws_iam_role" "this" {
  name                 = var.role_name
  description          = var.role_description
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "this" {
  for_each = toset(var.managed_policy_arns)

  role       = aws_iam_role.this.name
  policy_arn = each.value
}

data "aws_iam_policy_document" "inline" {
  for_each = var.inline_policies

  dynamic "statement" {
    for_each = each.value

    content {
      sid       = statement.value.sid
      effect    = statement.value.effect
      actions   = statement.value.actions
      resources = statement.value.resources

      dynamic "condition" {
        for_each = statement.value.conditions

        content {
          test     = condition.value.test
          variable = condition.value.variable
          values   = condition.value.values
        }
      }
    }
  }
}

resource "aws_iam_role_policy" "this" {
  for_each = var.inline_policies

  name   = each.key
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.inline[each.key].json
}
