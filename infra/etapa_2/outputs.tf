output "frontend_subnet_id" {
  value = aws_subnet.public_subnet.id
}

output "private_subnet_id" {
  value = aws_subnet.private_subnet.id
}

output "backend_ventas_alb_dns" {
    value = aws_lb.backend_ventas_alb.dns_name
}
output "backend_despacho_alb_dns" {
    value = aws_lb.backend_internal_alb.dns_name
}
output "mysql_private_ip" {
    value = aws_instance.innovatech_db.private_ip
}
output "frontend_url" {
    value = aws_lb.frontend_alb.dns_name
}