output "alb_public_dns" {
  description = "DNS publico do ALB para acesso ao sistema e a API"
  value       = module.network.alb_public_dns
}

output "frontend_public_ip" {
  description = "IP publico da EC2 Frontend"
  value       = module.frontend.primary_public_ip
}

output "backend_public_ip" {
  description = "IP publico da EC2 Backend (disponivel em dev para CD/SSH)"
  value       = module.backend.primary_public_ip
}

output "backend_private_ip" {
  description = "IP privado da EC2 Backend"
  value       = module.backend.primary_private_ip
}

output "database_endpoint" {
  description = "Endpoint DNS completo do Amazon RDS MySQL (com porta :3306)"
  value       = module.database.endpoint
}

output "database_address" {
  description = "Hostname DNS puro do Amazon RDS MySQL (sem porta)"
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
