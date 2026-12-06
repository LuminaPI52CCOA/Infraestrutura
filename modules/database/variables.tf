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

variable "instance_class" {
  description = "Classe da instancia Amazon RDS (ex: db.t3.micro em dev, db.t3.small em prod)"
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Armazenamento inicial alocado em GB (gp3)"
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Limite maximo de autoscaling de armazenamento em GB"
  type        = number
  default     = 50
}

variable "subnet_ids" {
  description = "Lista de IDs das sub-redes privadas de banco (minimo 2 AZs obrigatorias para DB Subnet Group)"
  type        = list(string)
}

variable "security_group_ids" {
  description = "Lista de Security Group IDs atribuidos ao Amazon RDS"
  type        = list(string)
}

variable "db_name" {
  description = "Nome do schema inicial do banco de dados (case-sensitive: Lumina)"
  type        = string
  default     = "Lumina"
}

variable "db_user" {
  description = "Usuario master do Amazon RDS MySQL (nunca usar root)"
  type        = string
  default     = "lumina_user"
}

variable "db_password" {
  description = "Senha do usuario master do Amazon RDS"
  type        = string
  sensitive   = true
  default     = "LuminaSecurePass2026!"
}

variable "multi_az" {
  description = "Habilita replicacao sincrona Multi-AZ com failover automatico (false em dev, true em prod)"
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Periodo de retencao de backups automatizados do RDS em dias (1 em dev, 7 em prod)"
  type        = number
  default     = 1
}
