# ==============================================================================
# Modulo Database: Amazon RDS for MySQL 8.0
# - dev:  Single-AZ (db.t3.micro, privado, backup 1 dia)
# - prod: Multi-AZ  (db.t3.small, privado, replicacao sincrona, backup 7 dias)
# ==============================================================================

resource "aws_db_subnet_group" "main" {
  name        = "${var.project_name}-db-subnet-group-${var.environment}"
  description = "DB Subnet Group privado Multi-AZ para Amazon RDS MySQL (${var.environment})"
  subnet_ids  = var.subnet_ids

  tags = {
    Name        = "${var.project_name}-db-subnet-group-${var.environment}"
    Tier        = "Database"
    Environment = var.environment
  }
}

resource "aws_db_parameter_group" "mysql8" {
  name        = "${var.project_name}-mysql8-params-${var.environment}"
  family      = "mysql8.0"
  description = "Parameter Group MySQL 8.0 para Lumina (utf8mb4, BRT UTC-3, TLS obrigatorio)"

  parameter {
    name  = "character_set_server"
    value = "utf8mb4"
  }

  parameter {
    name  = "collation_server"
    value = "utf8mb4_unicode_ci"
  }

  parameter {
    # AWS RDS MySQL 8.0 nao aceita "America/Sao_Paulo" no Parameter Group;
    # "America/Fortaleza" equivale ao Horario de Brasilia (UTC-3, sem DST).
    name  = "time_zone"
    value = "America/Fortaleza"
  }

  parameter {
    name  = "log_bin_trust_function_creators"
    value = "1"
  }

  parameter {
    # Parametro booleano no RDS Parameter Group aceita "0" ou "1" (1 = ON).
    name  = "require_secure_transport"
    value = "1"
  }

  tags = {
    Name        = "${var.project_name}-mysql8-params-${var.environment}"
    Tier        = "Database"
    Environment = var.environment
  }
}

resource "aws_db_instance" "main" {
  identifier     = "${var.project_name}-db-${var.environment}"
  engine         = "mysql"
  engine_version = "8.0"
  instance_class = var.instance_class # dev: db.t3.micro | prod: db.t3.small

  allocated_storage     = var.allocated_storage     # 20 GB
  max_allocated_storage = var.max_allocated_storage # 50 GB (autoscaling storage)
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name  = var.db_name     # "Lumina" (case-sensitive)
  username = var.db_user     # "lumina_user" (NUNCA "root")
  password = var.db_password # sensitive

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = var.security_group_ids
  parameter_group_name   = aws_db_parameter_group.mysql8.name

  multi_az            = var.multi_az # false em dev | true em prod
  publicly_accessible = false
  port                = 3306

  backup_retention_period = var.backup_retention_period # 1 em dev | 7 em prod
  backup_window           = "04:00-05:00"               # 01:00-02:00 BRT (antes da Lambda-Backup as 03:00 BRT)
  maintenance_window      = "sun:07:00-sun:08:00"

  auto_minor_version_upgrade = true
  apply_immediately          = true
  deletion_protection        = false
  skip_final_snapshot        = true

  enabled_cloudwatch_logs_exports = ["error", "slowquery"]

  tags = {
    Name        = "${var.project_name}-rds-${var.environment}"
    Tier        = "Database"
    Environment = var.environment
  }
}
