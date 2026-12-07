variable "project_name" {
  description = "Prefixo para identificacao e tags dos recursos"
  type        = string
  default     = "lumina"
}

variable "environment" {
  description = "Perfil de ambiente (dev ou prod)"
  type        = string
  default     = "dev"
}

variable "is_dev" {
  description = "Flag indicando modo economico (aloca na sub-rede publica com IP publico para downloads diretos sem NAT)"
  type        = bool
  default     = true
}

variable "instance_count" {
  description = "Quantidade de instancias backend (1 em dev, 2 em prod)"
  type        = number
  default     = 1
}

variable "instance_type" {
  description = "Tipo de instancia EC2"
  type        = string
  default     = "t3.small"
}

variable "subnet_ids" {
  description = "Lista de IDs de sub-rede onde as instancias serao criadas"
  type        = list(string)
}

variable "security_group_ids" {
  description = "Lista de Security Group IDs atribuidos ao backend"
  type        = list(string)
}

variable "key_name" {
  description = "Nome da chave SSH registrada na AWS"
  type        = string
  default     = "lumina-deploy-key"
}

variable "lab_instance_profile_name" {
  description = "Nome do IAM Instance Profile pré-existente no Learner Lab"
  type        = string
  default     = "LabInstanceProfile"
}

variable "db_host" {
  description = "Endpoint DNS (hostname) do Amazon RDS MySQL"
  type        = string
}

variable "db_name" {
  description = "Nome do schema do banco de dados (case-sensitive: Lumina)"
  type        = string
  default     = "Lumina"
}

variable "db_user" {
  description = "Usuario de acesso ao banco"
  type        = string
  default     = "lumina_user"
}

variable "db_password" {
  description = "Senha de acesso ao banco"
  type        = string
  sensitive   = true
  default     = "LuminaSecurePass2026!"
}

variable "jwt_secret" {
  description = "Chave secreta para assinatura dos tokens JWT"
  type        = string
  sensitive   = true
  default     = "minha-chave-secreta-super-segura-e-longa-para-o-jwt-token-lumina"
}

variable "jwt_validity" {
  description = "Tempo de validade do token JWT em milissegundos"
  type        = number
  default     = 86400000
}

variable "ocr_mode" {
  description = "Modo de execucao do pipeline OCR de anamnese (lambda ou local)"
  type        = string
  default     = "lambda"
}

variable "ocr_corrigir_lambda_name" {
  description = "Nome da AWS Lambda Corrigir Transcricao invocada pelo Back-end no pipeline de OCR"
  type        = string
  default     = "lumina-ocr-corrigir-transcricao-dev"
}

variable "backend_repo_url" {
  description = "URL do repositorio Git do Back-end"
  type        = string
  default     = "https://github.com/LuminaPI52CCOA/Back-end.git"
}

variable "backend_repo_branch" {
  description = "Branch a ser clonada durante a subida"
  type        = string
  default     = "main"
}

variable "target_group_arns" {
  description = "ARNs dos Target Groups para associacao automatica (ex: ALB Interno em prod)"
  type        = list(string)
  default     = []
}

variable "alexa_lwa_client_id" {
  description = "Client ID do Login with Amazon (LWA) para envio de lembretes da Alexa"
  type        = string
  sensitive   = true
  default     = ""
}

variable "alexa_lwa_client_secret" {
  description = "Client Secret do Login with Amazon (LWA) para envio de lembretes da Alexa"
  type        = string
  sensitive   = true
  default     = ""
}

variable "alexa_reminders_enabled" {
  description = "Flag para habilitar ou desabilitar o servico de lembretes proativos da Alexa"
  type        = bool
  default     = true
}

variable "aws_region" {
  description = "Regiao da AWS onde os recursos residem"
  type        = string
  default     = "us-east-1"
}

variable "s3_bucket_name" {
  description = "Nome do bucket S3 de armazenamento de midias clinicas"
  type        = string
  default     = "lumina-storage"
}

variable "s3_bronze_bucket_name" {
  description = "Nome do bucket S3 Bronze para logs e telemetria"
  type        = string
  default     = "lumina-bronze"
}

variable "s3_athena_results_bucket_name" {
  description = "Nome do bucket S3 para resultados de consultas do Amazon Athena (Grafana)"
  type        = string
  default     = "lumina-sptech-athena-results"
}

variable "ecr_image_url" {
  description = "URL completa da imagem Docker no ECR (ex: account.dkr.ecr.region.amazonaws.com/lumina-backend:latest)"
  type        = string
  default     = ""
}

variable "rabbitmq_host" {
  description = "Host ou endpoint privado do broker RabbitMQ"
  type        = string
  default     = "localhost"
}

variable "rabbitmq_port" {
  description = "Porta do protocolo AMQP do RabbitMQ"
  type        = number
  default     = 5672
}

variable "rabbitmq_username" {
  description = "Usuario do RabbitMQ"
  type        = string
  default     = "guest"
}

variable "rabbitmq_password" {
  description = "Senha do RabbitMQ"
  type        = string
  sensitive   = true
  default     = "guest"
}

variable "app_public_url" {
  description = "URL publica da aplicacao frontend/ALB para confirmacao 1-clique"
  type        = string
  default     = "http://localhost:5173"
}

variable "redis_enabled" {
  description = "Sobe um Redis (cache da agenda) na primeira instancia de backend e aponta todas para ele"
  type        = bool
  default     = true
}

variable "redis_password" {
  description = "Senha do Redis (use apenas letras e numeros)"
  type        = string
  sensitive   = true
  default     = "CHANGE_ME_REDIS_PASSWORD"
}

variable "redis_host_number" {
  description = "Posicao, dentro do CIDR da primeira sub-rede, do IP privado fixo da instancia que hospeda o Redis"
  type        = number
  default     = 250
}

variable "redis_maxmemory" {
  description = "Limite de memoria do Redis; ao atingir, as chaves menos usadas sao descartadas"
  type        = string
  default     = "128mb"
}

variable "root_volume_size" {
  description = "Tamanho em GB do volume EBS raiz da instancia EC2 de backend"
  type        = number
  default     = 20
}
