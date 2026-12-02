# ==============================================================================
# Camada Gold & Athena Catalog (Workgroup + Tabelas Externas Parquet)
# ==============================================================================

resource "aws_athena_workgroup" "lumina" {
  name          = "${var.project_name}_workgroup"
  force_destroy = true

  configuration {
    enforce_workgroup_configuration    = true
    publish_cloudwatch_metrics_enabled = true

    result_configuration {
      output_location = "s3://${module.s3_athena_results.bucket_name}/output/"
    }
  }

  tags = {
    Projeto   = "Lumina Odontológica"
    Component = "Athena Workgroup"
  }
}

resource "aws_glue_catalog_table" "gold_fluoreto_mensal_eta" {
  name          = "gold_fluoreto_mensal_eta"
  database_name = aws_athena_database.logs_db.name
  table_type    = "EXTERNAL_TABLE"
  description   = "Serie mensal de fluoreto (P95) e status CECOL/GM-MS 888 por ETA em Santo Andre"

  parameters = {
    "EXTERNAL"            = "TRUE"
    "classification"      = "parquet"
    "parquet.compression" = "SNAPPY"
  }

  storage_descriptor {
    location      = "s3://${module.s3_gold.bucket_name}/sisagua/gold_fluoreto_mensal_eta/"
    input_format  = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat"

    ser_de_info {
      name                  = "ParquetHiveSerDe"
      serialization_library = "org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe"
      parameters = {
        "serialization.format" = "1"
      }
    }

    columns {
      name = "ano_referencia"
      type = "int"
    }
    columns {
      name = "mes_referencia"
      type = "int"
    }
    columns {
      name = "periodo_data"
      type = "string"
    }
    columns {
      name = "municipio"
      type = "string"
    }
    columns {
      name = "tipo_abastecimento"
      type = "string"
    }
    columns {
      name = "nome_forma"
      type = "string"
    }
    columns {
      name = "nome_eta"
      type = "string"
    }
    columns {
      name = "tipo_filtracao"
      type = "string"
    }
    columns {
      name = "ponto_monitoramento"
      type = "string"
    }
    columns {
      name = "concentracao_fluoreto_p95"
      type = "double"
    }
    columns {
      name = "amostras_analisadas"
      type = "int"
    }
    columns {
      name = "amostras_acima_vmp"
      type = "int"
    }
    columns {
      name = "temperatura_media_c"
      type = "double"
    }
    columns {
      name = "status_conformidade"
      type = "string"
    }
  }
}

resource "aws_glue_catalog_table" "gold_parametros_agua_resumo" {
  name          = "gold_parametros_agua_resumo"
  database_name = aws_athena_database.logs_db.name
  table_type    = "EXTERNAL_TABLE"
  description   = "Consolidado de parametros fisico-quimicos da agua (Fluoreto, Cloro, Turbidez, pH, Cor)"

  parameters = {
    "EXTERNAL"            = "TRUE"
    "classification"      = "parquet"
    "parquet.compression" = "SNAPPY"
  }

  storage_descriptor {
    location      = "s3://${module.s3_gold.bucket_name}/sisagua/gold_parametros_agua_resumo/"
    input_format  = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat"

    ser_de_info {
      name                  = "ParquetHiveSerDe"
      serialization_library = "org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe"
      parameters = {
        "serialization.format" = "1"
      }
    }

    columns {
      name = "ano_referencia"
      type = "int"
    }
    columns {
      name = "mes_referencia"
      type = "int"
    }
    columns {
      name = "periodo_data"
      type = "string"
    }
    columns {
      name = "tipo_abastecimento"
      type = "string"
    }
    columns {
      name = "nome_forma"
      type = "string"
    }
    columns {
      name = "nome_eta"
      type = "string"
    }
    columns {
      name = "ponto_monitoramento"
      type = "string"
    }
    columns {
      name = "parametro"
      type = "string"
    }
    columns {
      name = "campo_metrica"
      type = "string"
    }
    columns {
      name = "valor_medido"
      type = "double"
    }
  }
}

resource "aws_glue_catalog_table" "gold_telemetria_resumo" {
  name          = "gold_telemetria_resumo"
  database_name = aws_athena_database.logs_db.name
  table_type    = "EXTERNAL_TABLE"
  description   = "Agregacao horaria de telemetria e logs HTTP/aplicacao para o Painel do Admin"

  parameters = {
    "EXTERNAL"            = "TRUE"
    "classification"      = "parquet"
    "parquet.compression" = "SNAPPY"
  }

  storage_descriptor {
    location      = "s3://${module.s3_gold.bucket_name}/logs/gold_telemetria_resumo/"
    input_format  = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat"

    ser_de_info {
      name                  = "ParquetHiveSerDe"
      serialization_library = "org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe"
      parameters = {
        "serialization.format" = "1"
      }
    }

    columns {
      name = "event_timestamp"
      type = "timestamp"
    }
    columns {
      name = "source"
      type = "string"
    }
    columns {
      name = "service_name"
      type = "string"
    }
    columns {
      name = "level"
      type = "string"
    }
    columns {
      name = "http_status"
      type = "int"
    }
    columns {
      name = "http_method"
      type = "string"
    }
    columns {
      name = "http_path"
      type = "string"
    }
    columns {
      name = "client_ip"
      type = "string"
    }
    columns {
      name = "total_ocorrencias"
      type = "bigint"
    }
  }
}

resource "aws_glue_catalog_table" "logs_silver_parquet" {
  name          = "logs_silver_parquet"
  database_name = aws_athena_database.logs_db.name
  table_type    = "EXTERNAL_TABLE"
  description   = "Logs padronizados em Apache Parquet particionados por fonte e data"

  parameters = {
    "EXTERNAL"            = "TRUE"
    "classification"      = "parquet"
    "parquet.compression" = "SNAPPY"
  }

  storage_descriptor {
    location      = "s3://${module.s3_silver.bucket_name}/logs/"
    input_format  = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.parquet.MapredParquetOutputFormat"

    ser_de_info {
      name                  = "ParquetHiveSerDe"
      serialization_library = "org.apache.hadoop.hive.ql.io.parquet.serde.ParquetHiveSerDe"
      parameters = {
        "serialization.format" = "1"
      }
    }

    columns {
      name = "event_timestamp"
      type = "timestamp"
    }
    columns {
      name = "level"
      type = "string"
    }
    columns {
      name = "message"
      type = "string"
    }
    columns {
      name = "http_status"
      type = "int"
    }
    columns {
      name = "http_method"
      type = "string"
    }
    columns {
      name = "http_path"
      type = "string"
    }
    columns {
      name = "client_ip"
      type = "string"
    }
    columns {
      name = "service_name"
      type = "string"
    }
    columns {
      name = "logger_class"
      type = "string"
    }
  }

  partition_keys {
    name = "source"
    type = "string"
  }
  partition_keys {
    name = "year"
    type = "string"
  }
  partition_keys {
    name = "month"
    type = "string"
  }
  partition_keys {
    name = "day"
    type = "string"
  }
}
