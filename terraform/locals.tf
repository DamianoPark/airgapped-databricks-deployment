locals {
  # Databricks control plane info for ap-northeast-2
  databricks_control_plane_domain = "seoul.cloud.databricks.com"
  databricks_account_principal    = "414351767826"

  # Korea (ap-northeast-2) VPC Endpoint Service Names
  vpce_service = {
    workspace = "com.amazonaws.vpce.ap-northeast-2.vpce-svc-0babb9bde64f34d7e" # REST API
    relay     = "com.amazonaws.vpce.ap-northeast-2.vpce-svc-0dc0e98a5800db5c4" # SCC Relay
    frontend  = "com.amazonaws.vpce.ap-northeast-2.vpce-svc-0eda2860bd3ffdc62" # Service-Direct
  }

  # SCC relay domain for Route 53 PHZ
  scc_relay_domain = "tunnel.ap-northeast-2.cloud.databricks.com"

  # Common tags
  tags = merge(var.tags, {
    Project     = var.resource_prefix
    Environment = "private-link"
    ManagedBy   = "terraform"
  })
}
