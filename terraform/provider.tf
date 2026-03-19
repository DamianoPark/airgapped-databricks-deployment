provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = var.resource_prefix
      Environment = "private-link"
      ManagedBy   = "terraform"
    }
  }
}

# Account-level Databricks provider (OAuth U2M via CLI profile)
provider "databricks" {
  alias      = "mws"
  host       = "https://accounts.cloud.databricks.com"
  account_id = var.databricks_account_id
  profile    = "db-airgap-account"
}

# Workspace-level Databricks provider (OAuth U2M via CLI profile)
provider "databricks" {
  alias   = "workspace"
  host    = databricks_mws_workspaces.this.workspace_url
  profile = "db-airgap-account"
}
