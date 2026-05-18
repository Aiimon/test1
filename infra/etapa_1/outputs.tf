output "backend_ecr" {
  value = aws_ecr_repository.backend_ventas.repository_url
}
output "backendAPI_ecr" {
  value = aws_ecr_repository.backend_api.repository_url
}
output "frontend_ecr" {
  value = aws_ecr_repository.frontend.repository_url
}