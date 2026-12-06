output "endpoint" {
  description = "Endpoint DNS completo da instancia Amazon RDS (inclui porta :3306)"
  value       = aws_db_instance.main.endpoint
}

output "address" {
  description = "Hostname DNS puro da instancia Amazon RDS (sem porta, usado por JDBC e Lambda-Backup)"
  value       = aws_db_instance.main.address
}

output "port" {
  description = "Porta TCP do Amazon RDS MySQL"
  value       = aws_db_instance.main.port
}

output "db_instance_id" {
  description = "Identificador da instancia Amazon RDS"
  value       = aws_db_instance.main.id
}

output "db_instance_arn" {
  description = "ARN da instancia Amazon RDS"
  value       = aws_db_instance.main.arn
}
