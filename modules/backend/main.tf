data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical oficial

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_caller_identity" "current" {}

data "aws_iam_instance_profile" "lab_profile" {
  name = var.lab_instance_profile_name
}

# Redis (cache da agenda): um unico Redis, no container da PRIMEIRA instancia de backend,
# compartilhado por todas. Como as instancias nascem do mesmo recurso com count, a segunda nao
# pode referenciar o IP da primeira (ciclo); por isso a primeira recebe um IP privado fixo,
# calculado a partir do CIDR da sub-rede, e todas apontam para ele.
data "aws_subnet" "redis" {
  count = var.redis_enabled ? 1 : 0
  id    = var.subnet_ids[0]
}

locals {
  redis_host = var.redis_enabled ? cidrhost(data.aws_subnet.redis[0].cidr_block, var.redis_host_number) : "localhost"
}

locals {
  backend_image = var.ecr_image_url != "" ? var.ecr_image_url : "${data.aws_caller_identity.current.account_id}.dkr.ecr.${var.aws_region}.amazonaws.com/lumina-backend:latest"
}

resource "aws_instance" "backend" {
  count                  = var.instance_count
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = var.subnet_ids[count.index % length(var.subnet_ids)]
  private_ip             = var.redis_enabled && count.index == 0 ? local.redis_host : null
  vpc_security_group_ids = var.security_group_ids
  iam_instance_profile   = data.aws_iam_instance_profile.lab_profile.name
  key_name               = var.key_name != "" ? var.key_name : null

  associate_public_ip_address = var.is_dev

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "optional"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    delete_on_termination = true
  }

  user_data = <<-EOF
              #!/bin/bash
              set -e
              export DEBIAN_FRONTEND=noninteractive

              exec > >(tee -a /var/log/backend-provision.log) 2>&1

              # 1. Instalar dependencias basicas, Docker Engine e Docker Compose
              apt-get update -y
              apt-get install -y ca-certificates curl gnupg jq awscli git

              install -m 0755 -d /etc/apt/keyrings
              curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg --yes
              chmod a+r /etc/apt/keyrings/docker.gpg

              echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

              apt-get update -y
              apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
              apt-get clean && rm -rf /var/lib/apt/lists/*

              # Rotacao global de logs dos containers para evitar esgotamento de disco
              mkdir -p /etc/docker
              cat << 'DAEMON' > /etc/docker/daemon.json
              {
                "log-driver": "json-file",
                "log-opts": {
                  "max-size": "10m",
                  "max-file": "3"
                }
              }
              DAEMON

              systemctl enable docker
              systemctl start docker

              mkdir -p /opt/lumina-backend
              cd /opt/lumina-backend

              # 2. Escrever arquivo de variaveis .env (com permissao restrita)
              cat << 'ENV' > /opt/lumina-backend/.env
              SPRING_APPLICATION_NAME=backend
              SPRING_DATASOURCE_URL=jdbc:mysql://${var.db_host}:3306/${var.db_name}?useUnicode=true&characterEncoding=UTF-8&sslMode=REQUIRED&serverTimezone=America/Sao_Paulo
              SPRING_DATASOURCE_USERNAME=${var.db_user}
              SPRING_DATASOURCE_PASSWORD=${var.db_password}
              SPRING_FLYWAY_ENABLED=true
              SPRING_FLYWAY_BASELINE_ON_MIGRATE=true
              SPRING_FLYWAY_BASELINE_VERSION=1
              SPRING_JPA_HIBERNATE_DDL_AUTO=none
              SERVER_SERVLET_ENCODING_CHARSET=UTF-8
              SERVER_SERVLET_ENCODING_FORCE=true
              SPRING_SERVLET_MULTIPART_MAX_FILE_SIZE=10MB
              SPRING_SERVLET_MULTIPART_MAX_REQUEST_SIZE=10MB
              MANAGEMENT_ENDPOINTS_WEB_EXPOSURE_INCLUDE=health,info
              MANAGEMENT_ENDPOINT_HEALTH_SHOW_DETAILS=never
              MANAGEMENT_HEALTH_MAIL_ENABLED=false
              JWT_SECRET=${var.jwt_secret}
              JWT_VALIDITY=${var.jwt_validity}
              LUMINA_OCR_MODE=${var.ocr_mode}
              AWS_LAMBDA_OCR_CORRIGIR_NAME=${var.ocr_corrigir_lambda_name}
              ALEXA_LWA_CLIENT_ID=${var.alexa_lwa_client_id}
              ALEXA_LWA_CLIENT_SECRET=${var.alexa_lwa_client_secret}
              AWS_REGION=${var.aws_region}
              AWS_S3_BUCKET_NAME=${var.s3_bucket_name}
              BUCKET_BRONZE=${var.s3_bronze_bucket_name}
              ENVIRONMENT=${var.environment}
              SPRING_RABBITMQ_HOST=${var.rabbitmq_host}
              SPRING_RABBITMQ_PORT=${var.rabbitmq_port}
              SPRING_RABBITMQ_USERNAME=${var.rabbitmq_username}
              SPRING_RABBITMQ_PASSWORD=${var.rabbitmq_password}
              SPRING_RABBITMQ_LISTENER_SIMPLE_DEFAULT_REQUEUE_REJECTED=false
              SPRING_RABBITMQ_LISTENER_SIMPLE_RETRY_ENABLED=true
              SPRING_RABBITMQ_LISTENER_SIMPLE_RETRY_MAX_ATTEMPTS=3
              SPRING_RABBITMQ_LISTENER_SIMPLE_RETRY_INITIAL_INTERVAL=1000ms
              SPRING_RABBITMQ_LISTENER_SIMPLE_RETRY_MULTIPLIER=2.0
              APP_PUBLIC_URL=${var.app_public_url}
              LUMINA_CACHE_AGENDA_ENABLED=${var.redis_enabled}
              SPRING_DATA_REDIS_HOST=${local.redis_host}
              SPRING_DATA_REDIS_PORT=6379
              SPRING_DATA_REDIS_PASSWORD=${var.redis_password}
              ENV
              chmod 600 /opt/lumina-backend/.env

              # Senha do Redis em arquivo proprio: o container do Redis nao precisa dos segredos do backend
              cat << 'REDISENV' > /opt/lumina-backend/redis.env
              REDIS_PASSWORD=${var.redis_password}
              REDISENV
              chmod 600 /opt/lumina-backend/redis.env

              # 3. Configuracao do Fluent Bit (fluent-bit.conf e parsers.conf)
              cat << 'FBCONF' > /opt/lumina-backend/fluent-bit.conf
              [SERVICE]
                  Flush        1
                  Daemon       Off
                  Log_Level    info
                  Parsers_File parsers.conf
                  HTTP_Server  On
                  HTTP_Listen  0.0.0.0
                  HTTP_Port    2020
                  Storage.path /tmp/fluent-bit/storage
                  Storage.sync normal

              [INPUT]
                  Name             tail
                  Tag              containers.docker
                  Path             /var/lib/docker/containers/*/*.log,/var/log/containers/*.log
                  Parser           docker
                  Mem_Buf_Limit    10MB
                  Refresh_Interval 5
                  Skip_Long_Lines  On
                  DB               /tmp/fluent-bit/tail-containers.db

              [INPUT]
                  Name             tail
                  Tag              app.backend
                  Path             /var/log/backend/*.log
                  Parser           spring_boot
                  Mem_Buf_Limit    10MB
                  Refresh_Interval 5
                  DB               /tmp/fluent-bit/tail-backend.db

              [FILTER]
                  Name         record_modifier
                  Match        *
                  Record       project lumina
                  Record       tier bronze
                  Record       environment ${var.environment}

              [OUTPUT]
                  Name            s3
                  Match           containers.*
                  region          ${var.aws_region}
                  bucket          ${var.s3_bronze_bucket_name}
                  total_file_size 10M
                  upload_timeout  1m
                  use_put_object  On
                  compression     gzip
                  s3_key_format   /logs/containers/%Y/%m/%d/$TAG-$UUID.json.gz
                  store_dir       /tmp/fluent-bit/s3

              [OUTPUT]
                  Name            s3
                  Match           app.backend
                  region          ${var.aws_region}
                  bucket          ${var.s3_bronze_bucket_name}
                  total_file_size 10M
                  upload_timeout  1m
                  use_put_object  On
                  compression     gzip
                  s3_key_format   /logs/backend/%Y/%m/%d/$TAG-$UUID.json.gz
                  store_dir       /tmp/fluent-bit/s3

              [OUTPUT]
                  Name            stdout
                  Match           *
                  Format          json_lines
              FBCONF

              cat << 'PARSERS' > /opt/lumina-backend/parsers.conf
              [PARSER]
                  Name        json
                  Format      json
                  Time_Key    time
                  Time_Format %Y-%m-%dT%H:%M:%S.%L
                  Time_Keep   On

              [PARSER]
                  Name        docker
                  Format      json
                  Time_Key    time
                  Time_Format %Y-%m-%dT%H:%M:%S.%L%z
                  Time_Keep   On

              [PARSER]
                  Name        spring_boot
                  Format      regex
                  Regex       ^(?<time>\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}(?:Z|[+-]\d{2}:\d{2}))\s+(?<level>[A-Z]+)\s+(?<pid>\d+)\s+---\s+\[(?<service>[^\]]*)\]\s+\[(?<thread>[^\]]*)\]\s+(?<logger>[^\s]+)\s*:\s*(?<message>.*)$
              PARSERS

              # 4. Provisioning do Grafana (Amazon Athena - Camada Gold/Silver)
              mkdir -p /opt/lumina-backend/grafana/provisioning/datasources /opt/lumina-backend/grafana/provisioning/dashboards/json

              cat << 'ATHENA_DS' > /opt/lumina-backend/grafana/provisioning/datasources/athena.yml
              apiVersion: 1

              datasources:
                - name: Amazon Athena - Lumina Gold
                  type: grafana-athena-datasource
                  uid: lumina-athena-gold
                  access: proxy
                  isDefault: true
                  editable: true
                  jsonData:
                    authType: default
                    defaultRegion: ${var.aws_region}
                    catalog: AwsDataCatalog
                    database: lumina_logs_db
                    workgroup: primary
                    outputLocation: s3://${var.s3_athena_results_bucket_name}/output/
              ATHENA_DS

              cat << 'DASH_PROV' > /opt/lumina-backend/grafana/provisioning/dashboards/dashboards.yml
              apiVersion: 1

              providers:
                - name: "Lumina Dashboards"
                  orgId: 1
                  folder: "Lumina"
                  type: file
                  disableDeletion: false
                  updateIntervalSeconds: 30
                  allowUiUpdates: true
                  options:
                    path: /etc/grafana/provisioning/dashboards/json
                    foldersFromFilesStructure: false
              DASH_PROV

              TMP_REPO=$(mktemp -d)
              if git clone --depth 1 --branch "${var.backend_repo_branch}" --filter=blob:none --sparse "${var.backend_repo_url}" "$TMP_REPO" 2>/dev/null; then
                git -C "$TMP_REPO" sparse-checkout set grafana/provisioning/dashboards/json 2>/dev/null || true
                cp -f "$TMP_REPO"/grafana/provisioning/dashboards/json/*.json /opt/lumina-backend/grafana/provisioning/dashboards/json/ 2>/dev/null || true
              fi
              rm -rf "$TMP_REPO"

              # 5. Criar docker-compose.yml
              cat << 'COMPOSE' > /opt/lumina-backend/docker-compose.yml
              services:
                backend:
                  image: ${local.backend_image}
                  container_name: lumina-backend
                  restart: unless-stopped
                  env_file: .env
                  ports:
                    - "8080:8080"
                  volumes:
                    - backend_logs:/var/log/backend
                  environment:
                    - LOGGING_FILE_NAME=/var/log/backend/app.log
                    - LOGGING_LOGBACK_ROLLINGPOLICY_MAX_FILE_SIZE=10MB
                    - LOGGING_LOGBACK_ROLLINGPOLICY_MAX_HISTORY=3
                    - LOGGING_LOGBACK_ROLLINGPOLICY_TOTAL_SIZE_CAP=50MB
                  labels:
                    - com.centurylinklabs.watchtower.enable=true

                fluent-bit:
                  image: fluent/fluent-bit:latest
                  container_name: lumina-fluent-bit
                  restart: unless-stopped
                  depends_on:
                    - backend
                  environment:
                    - AWS_REGION=${var.aws_region}
                    - BUCKET_BRONZE=${var.s3_bronze_bucket_name}
                    - ENVIRONMENT=${var.environment}
                  ports:
                    - "2020:2020"
                  volumes:
                    - ./fluent-bit.conf:/fluent-bit/etc/fluent-bit.conf:ro
                    - ./parsers.conf:/fluent-bit/etc/parsers.conf:ro
                    - backend_logs:/var/log/backend:ro
                    - /var/lib/docker/containers:/var/lib/docker/containers:ro
                    - /var/run/docker.sock:/var/run/docker.sock:ro

                grafana:
                  image: grafana/grafana:latest
                  container_name: lumina-grafana
                  restart: unless-stopped
                  ports:
                    - "3000:3000"
                  environment:
                    - GF_SECURITY_ADMIN_USER=admin
                    - GF_SECURITY_ADMIN_PASSWORD=admin
                    - GF_AUTH_ANONYMOUS_ENABLED=true
                    - GF_AUTH_ANONYMOUS_ORG_ROLE=Viewer
                    - GF_SECURITY_ALLOW_EMBEDDING=true
                    - GF_AWS_PROFILES=default
                    - GF_INSTALL_PLUGINS=grafana-athena-datasource
                    - AWS_REGION=${var.aws_region}
                    - AWS_SDK_LOAD_CONFIG=1
                    - BUCKET_ATHENA_RESULTS=${var.s3_athena_results_bucket_name}
                  volumes:
                    - ./grafana/provisioning:/etc/grafana/provisioning:ro
                    - grafana_data:/var/lib/grafana

              %{if var.redis_enabled && count.index == 0}
                # Cache compartilhado pelas instancias de backend. So cache: sem persistencia em disco.
                redis:
                  image: redis:7-alpine
                  container_name: lumina-redis
                  restart: unless-stopped
                  env_file: redis.env
                  command: sh -c 'exec redis-server --requirepass "$$REDIS_PASSWORD" --maxmemory ${var.redis_maxmemory} --maxmemory-policy allkeys-lru --save "" --appendonly no'
                  ports:
                    - "6379:6379"
                  labels:
                    - com.centurylinklabs.watchtower.enable=false
              %{endif}
                watchtower:
                  image: containrrr/watchtower:latest
                  container_name: lumina-watchtower
                  restart: unless-stopped
                  environment:
                    - AWS_REGION=${var.aws_region}
                    - DOCKER_CONFIG=/docker-config
                    - WATCHTOWER_LABEL_ENABLE=true
                    - WATCHTOWER_POLL_INTERVAL=20
                    - WATCHTOWER_CLEANUP=true
                    - WATCHTOWER_ROLLING_RESTART=true
                  volumes:
                    - /var/run/docker.sock:/var/run/docker.sock
                    - /root/.docker:/docker-config:ro

              volumes:
                backend_logs:
                grafana_data:
              COMPOSE

              # 6. Autenticar no Amazon ECR via IMDSv2 / LabRole e renovar token a cada 6h (expira em 12h)
              cat << 'ECRLOGIN' > /usr/local/bin/lumina-ecr-login.sh
              #!/bin/bash
              set -euo pipefail
              mkdir -p /root/.docker
              TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600" || true)
              if [ -n "$TOKEN" ]; then
                REGION=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/region)
                ACCOUNT_ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/dynamic/instance-identity/document | jq -r .accountId)
              else
                REGION=$(curl -s http://169.254.169.254/latest/meta-data/placement/region)
                ACCOUNT_ID=$(curl -s http://169.254.169.254/latest/dynamic/instance-identity/document | jq -r .accountId)
              fi
              HOME=/root aws ecr get-login-password --region "$REGION" | HOME=/root docker login --username AWS --password-stdin "$${ACCOUNT_ID}.dkr.ecr.$${REGION}.amazonaws.com"
              ECRLOGIN
              chmod 700 /usr/local/bin/lumina-ecr-login.sh

              cat << 'CRON' > /etc/cron.d/lumina-ecr-login
              SHELL=/bin/bash
              PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
              0 */6 * * * root /usr/local/bin/lumina-ecr-login.sh >> /var/log/ecr-login.log 2>&1
              CRON
              chmod 644 /etc/cron.d/lumina-ecr-login

              /usr/local/bin/lumina-ecr-login.sh || true

              # 7. Criar servico systemd lumina-docker para resiliencia no boot
              cat << 'SERVICE' > /etc/systemd/system/lumina-docker.service
              [Unit]
              Description=Lumina Backend Docker Compose Application
              Requires=docker.service
              After=docker.service network-online.target

              [Service]
              Type=oneshot
              RemainAfterExit=yes
              WorkingDirectory=/opt/lumina-backend
              ExecStartPre=-/usr/local/bin/lumina-ecr-login.sh
              ExecStart=/usr/bin/docker compose up -d
              ExecStop=/usr/bin/docker compose down
              TimeoutStartSec=0

              [Install]
              WantedBy=multi-user.target
              SERVICE

              systemctl daemon-reload
              systemctl enable lumina-docker
              systemctl start lumina-docker
              EOF

  tags = {
    Name        = "${var.project_name}-backend-${count.index + 1}-${var.environment}"
    Tier        = "Backend"
    Environment = var.environment
  }
}

locals {
  tg_attachments = flatten([
    for instance_idx, instance in aws_instance.backend : [
      for tg_idx, tg_arn in var.target_group_arns : {
        key       = "${instance_idx}-${tg_idx}"
        target_id = instance.id
        tg_arn    = tg_arn
      }
    ]
  ])
}

resource "aws_lb_target_group_attachment" "backend" {
  for_each         = { for item in local.tg_attachments : item.key => item }
  target_group_arn = each.value.tg_arn
  target_id        = each.value.target_id
  port             = 8080
}
