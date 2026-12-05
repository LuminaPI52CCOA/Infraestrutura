data "aws_caller_identity" "current" {}

locals {
  bucket_name = var.append_account_id ? "${var.bucket_name}-${data.aws_caller_identity.current.account_id}" : var.bucket_name
}

resource "aws_cloudformation_stack" "bucket" {
  name = "cf-s3-${local.bucket_name}"

  template_body = jsonencode({
    AWSTemplateFormatVersion = "2010-09-09"
    Description              = "S3 Bucket ${local.bucket_name} provisioned via CloudFormation to bypass Vocareum SCP ObjectLock restrictions"
    Resources = {
      S3Bucket = {
        Type = "AWS::S3::Bucket"
        Properties = merge(
          {
            BucketName = local.bucket_name
            PublicAccessBlockConfiguration = {
              BlockPublicAcls       = true
              BlockPublicPolicy     = true
              IgnorePublicAcls      = true
              RestrictPublicBuckets = true
            }
          },
          var.enable_cors ? {
            CorsConfiguration = {
              CorsRules = [
                {
                  AllowedHeaders = ["*"]
                  AllowedMethods = ["GET", "PUT", "POST", "HEAD"]
                  AllowedOrigins = ["*"]
                  ExposedHeaders = ["ETag"]
                  MaxAge         = 3600
                }
              ]
            }
          } : {},
          var.enable_event_notification ? {
            NotificationConfiguration = {
              EventBridgeConfiguration = {
                EventBridgeEnabled = true
              }
            }
          } : {},
          var.enable_ocr_temp_lifecycle ? {
            LifecycleConfiguration = {
              Rules = [
                {
                  Id               = "ExpireOcrTempObjectsAfter1Day"
                  Prefix           = "ocr-temp/"
                  Status           = "Enabled"
                  ExpirationInDays = 1
                }
              ]
            }
          } : {},
          length(var.tags) > 0 ? {
            Tags = [
              for k, v in var.tags : {
                Key   = k
                Value = v
              }
            ]
          } : {}
        )
      }
    }
    Outputs = {
      BucketName = {
        Value       = { "Ref" = "S3Bucket" }
        Description = "Name of the created bucket"
      }
      BucketArn = {
        Value       = { "Fn::GetAtt" = ["S3Bucket", "Arn"] }
        Description = "ARN of the created bucket"
      }
    }
  })

  tags = var.tags
}
