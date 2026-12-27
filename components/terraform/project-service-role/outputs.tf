output "role_arn" {
  description = "Set as the role of the project's function or service"
  value       = aws_iam_role.this.arn
}
