output "role_arn" {
  description = "Set as the repository's AWS_ROLE_ARN secret"
  value       = aws_iam_role.this.arn
}
