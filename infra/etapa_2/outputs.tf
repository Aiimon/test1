output "cluster_name" {
    value = aws_eks_cluster.eks_cluster.name
}
output "cluster_endpoint" {
    value = aws_eks_cluster.eks_cluster.endpoint
}
output "backend_ventas_ecr_url" {
    value = data.aws_ecr_repository.backend_ventas_repo.repository_url
}
output "backend_despacho_ecr_url" {
    value = data.aws_ecr_repository.backend_despacho_repo.repository_url
}
output "frontend_ecr_url" {
    value = data.aws_ecr_repository.frontend_repo.repository_url
}