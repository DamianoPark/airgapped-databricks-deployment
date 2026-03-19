################################################################################
# Workspace-level Configuration
# NOTE: These resources require network access to the workspace URL.
# In air-gapped mode, run terraform apply from inside the VPC (bastion host)
# or after configuring VPN/proxy to the workspace.
################################################################################

# Uncomment and apply from within the VPC (bastion host):

# resource "databricks_storage_credential" "unity_catalog" {
#   provider = databricks.workspace
#
#   name = "${var.resource_prefix}-uc-credential"
#   aws_iam_role {
#     role_arn = aws_iam_role.unity_catalog.arn
#   }
#
#   depends_on = [databricks_mws_workspaces.this]
# }

# resource "databricks_external_location" "unity_catalog" {
#   provider = databricks.workspace
#
#   name            = "${var.resource_prefix}-uc-location"
#   url             = "s3://${aws_s3_bucket.unity_catalog.id}"
#   credential_name = databricks_storage_credential.unity_catalog.name
#
#   depends_on = [databricks_mws_workspaces.this]
# }

# resource "databricks_workspace_conf" "this" {
#   provider = databricks.workspace
#
#   custom_config = {
#     "enableDbfsFileBrowser"         = "false"
#     "enableWebTerminal"             = "false"
#     "enableExportNotebook"          = "false"
#     "enableNotebookTableClipboard"  = "false"
#   }
#
#   depends_on = [databricks_mws_workspaces.this]
# }
