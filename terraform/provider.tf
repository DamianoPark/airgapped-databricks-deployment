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

# Account-level Databricks provider (for MWS resources)
provider "databricks" {
  alias      = "mws"
  host       = "https://accounts.cloud.databricks.com"
  account_id = var.databricks_account_id
}

# Workspace-level Databricks provider (for workspace config after creation)
provider "databricks" {
  alias = "workspace"
  host  = databricks_mws_workspaces.this.workspace_url
}
