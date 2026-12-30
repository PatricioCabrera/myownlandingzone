# Atmos passes stage to every component, so it is declared even where unused.
# tflint-ignore: terraform_unused_declarations
variable "stage" {
  description = "Stack name, set by Atmos"
  type        = string
}

variable "aws_region" {
  description = "Region for the AWS provider. IAM is global."
  type        = string
}

variable "account_id" {
  description = "The only AWS account this stack may run against. The provider refuses any other."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "Set account_id in the stack to a 12-digit AWS account ID."
  }
}

variable "project" {
  description = "Project that uses the role, for the Project tag"
  type        = string
}

variable "role_name" {
  description = "Name of the IAM role. Changing it replaces the role and breaks the repository's AWS_ROLE_ARN."
  type        = string
}

variable "role_description" {
  description = "Description of the IAM role"
  type        = string
  default     = "Assumed by GitHub Actions through OIDC"
}

variable "github_subjects" {
  description = "Full OIDC sub claims allowed to assume the role, such as repo:<owner>/<repo>:pull_request"
  type        = list(string)

  validation {
    condition     = length(var.github_subjects) > 0 && alltrue([for s in var.github_subjects : startswith(s, "repo:") && !strcontains(s, "*")])
    error_message = "Each subject must start with repo: and contain no wildcard."
  }
}

variable "managed_policy_arns" {
  description = "AWS managed or customer managed policies to attach"
  type        = list(string)
  default     = []
}

variable "inline_policies" {
  description = "Inline policies by name. Each is a list of statements. effect is Allow unless a broader grant needs an exception."
  type = map(list(object({
    sid       = optional(string)
    effect    = optional(string, "Allow")
    actions   = list(string)
    resources = list(string)
    conditions = optional(list(object({
      test     = string
      variable = string
      values   = list(string)
    })), [])
  })))
  default = {}

  validation {
    condition     = alltrue([for s in flatten(values(var.inline_policies)) : contains(["Allow", "Deny"], s.effect)])
    error_message = "effect must be Allow or Deny."
  }
}
