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
  description = "Name of the IAM role. Changing it replaces the role."
  type        = string
}

variable "role_description" {
  description = "Description of the IAM role"
  type        = string
  default     = "Assumed by one of the project's services"
}

variable "trusted_service" {
  description = "The only AWS service allowed to assume the role, such as lambda.amazonaws.com"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9.-]+\\.amazonaws\\.com$", var.trusted_service))
    error_message = "Set one AWS service principal, such as lambda.amazonaws.com."
  }
}

variable "inline_policies" {
  description = "Inline policies by name. Each is a list of Allow statements."
  type = map(list(object({
    sid       = optional(string)
    actions   = list(string)
    resources = list(string)
    conditions = optional(list(object({
      test     = string
      variable = string
      values   = list(string)
    })), [])
  })))
  default = {}
}
