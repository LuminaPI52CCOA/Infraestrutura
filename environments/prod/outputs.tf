output "alb_public_dns" {
  description = "DNS publico do ALB para acesso ao frontend e endpoints externos"
  value       = module.network.alb_public_dns
}

output "alb_internal_dns" {
  description = "DNS interno do ALB para distribuicao de carga na camada backend"
  value       = module.network.alb_internal_dns
}

output "bastion_public_ip" {
  description = "IP publico do Bastion Host para saltos SSH administrativos"
  value       = aws_instance.bastion.public_ip
}

output "frontend_private_ips" {
  description = "IPs privados das instancias frontend"
  value       = module.frontend.private_ips
}

output "backend_private_ips" {
  description = "IPs privados das instancias backend"
  value       = module.backend.private_ips
}

output "database_endpoint" {
  description = "Endpoint DNS completo do Amazon RDS MySQL Multi-AZ (com porta :3306)"
  value       = module.database.endpoint
}

output "database_address" {
  description = "Hostname DNS puro do Amazon RDS MySQL Multi-AZ (sem porta)"
  value       = module.database.address
}

output "database_port" {
  description = "Porta TCP do Amazon RDS MySQL"
  value       = module.database.port
}

output "database_instance_id" {
  description = "Identificador da instancia Amazon RDS MySQL"
  value       = module.database.db_instance_id
}

output "lambda_arn" {
  description = "ARN da funcao Lambda da Skill Alexa"
  value       = module.alexa.lambda_arn
}

output "lambda_function_name" {
  description = "Nome da funcao Lambda da Skill Alexa"
  value       = module.alexa.function_name
}

output "resumo_lambda_arn" {
  description = "ARN da funcao Lambda de Resumo Diario (Gemini)"
  value       = module.alexa.resumo_lambda_arn
}

output "resumo_lambda_function_name" {
  description = "Nome da funcao Lambda de Resumo Diario (Gemini)"
  value       = module.alexa.resumo_function_name
}

output "ocr_corrigir_lambda_arn" {
  description = "ARN da funcao Lambda OCR Corrigir Transcricao"
  value       = module.ocr.corrigir_lambda_arn
}

output "ocr_corrigir_function_name" {
  description = "Nome da funcao Lambda OCR Corrigir Transcricao"
  value       = module.ocr.corrigir_function_name
}

output "ocr_formatar_lambda_arn" {
  description = "ARN da funcao Lambda OCR Formatar JSON"
  value       = module.ocr.formatar_lambda_arn
}

output "ocr_formatar_function_name" {
  description = "Nome da funcao Lambda OCR Formatar JSON"
  value       = module.ocr.formatar_function_name
}

output "lambda_backup_arn" {
  description = "ARN da funcao Lambda de Backup Automatizado do Banco de Dados"
  value       = module.backup.lambda_backup_arn
}

output "backup_bucket_name" {
  description = "Nome do bucket S3 dedicado aos backups em producao"
  value       = module.backup.backup_bucket_name
}

output "backup_sns_topic_arn" {
  description = "ARN do topico SNS de notificacoes de backup"
  value       = module.backup.sns_topic_arn
}

