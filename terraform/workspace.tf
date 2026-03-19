################################################################################
# Databricks MWS Credentials Configuration
################################################################################

resource "databricks_mws_credentials" "this" {
  provider = databricks.mws

  account_id       = var.databricks_account_id
  credentials_name = "${var.resource_prefix}-credentials"
  role_arn         = aws_iam_role.cross_account.arn
}

################################################################################
# Databricks MWS Storage Configuration
################################################################################

resource "databricks_mws_storage_configurations" "this" {
  provider = databricks.mws

  account_id                 = var.databricks_account_id
  storage_configuration_name = "${var.resource_prefix}-storage"
  bucket_name                = aws_s3_bucket.root.id
}

################################################################################
# Databricks MWS Network Configuration
################################################################################

resource "databricks_mws_networks" "this" {
  provider = databricks.mws

  account_id   = var.databricks_account_id
  network_name = "${var.resource_prefix}-network"

  vpc_id = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets
  security_group_ids = [aws_security_group.compute.id]

  vpc_endpoints {
    rest_api     = [databricks_mws_vpc_endpoint.workspace.vpc_endpoint_id]
    dataplane_relay = [databricks_mws_vpc_endpoint.relay.vpc_endpoint_id]
  }
}

################################################################################
# Databricks MWS Workspace
################################################################################

resource "databricks_mws_workspaces" "this" {
  provider = databricks.mws

  account_id     = var.databricks_account_id
  workspace_name = "${var.resource_prefix}-workspace"
  aws_region     = var.region

  credentials_id                  = databricks_mws_credentials.this.credentials_id
  storage_configuration_id        = databricks_mws_storage_configurations.this.storage_configuration_id
  network_id                      = databricks_mws_networks.this.network_id
  private_access_settings_id      = databricks_mws_private_access_settings.this.private_access_settings_id
  managed_services_customer_managed_key_id = databricks_mws_customer_managed_keys.managed_services.customer_managed_key_id
  storage_customer_managed_key_id          = databricks_mws_customer_managed_keys.workspace_storage.customer_managed_key_id

  token {}

  depends_on = [
    aws_vpc_endpoint.workspace,
    aws_vpc_endpoint.relay,
    aws_vpc_endpoint.frontend,
    aws_vpc_endpoint.s3,
    aws_vpc_endpoint.sts,
    aws_vpc_endpoint.kinesis,
    aws_route53_record.databricks_cp,
    aws_route53_record.scc_relay,
  ]
}
