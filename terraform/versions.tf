terraform {
  required_version = ">= 1.3"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.76"
    }
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.84"
    }
  }
}
