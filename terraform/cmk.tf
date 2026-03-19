################################################################################
# KMS Key: Workspace Storage (Root S3 bucket encryption)
################################################################################

resource "aws_kms_key" "workspace_storage" {
  description             = "${var.resource_prefix} - Workspace Storage Encryption"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  policy = data.aws_iam_policy_document.cmk_policy.json

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-workspace-storage-cmk"
  })
}

resource "aws_kms_alias" "workspace_storage" {
  name          = "alias/${var.resource_prefix}-workspace-storage"
  target_key_id = aws_kms_key.workspace_storage.key_id
}

################################################################################
# KMS Key: Managed Services (Notebook, Secret encryption)
################################################################################

resource "aws_kms_key" "managed_services" {
  description             = "${var.resource_prefix} - Managed Services Encryption"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  policy = data.aws_iam_policy_document.cmk_policy.json

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-managed-services-cmk"
  })
}

resource "aws_kms_alias" "managed_services" {
  name          = "alias/${var.resource_prefix}-managed-services"
  target_key_id = aws_kms_key.managed_services.key_id
}

################################################################################
# KMS Key: Unity Catalog
################################################################################

resource "aws_kms_key" "unity_catalog" {
  description             = "${var.resource_prefix} - Unity Catalog Encryption"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  policy = data.aws_iam_policy_document.cmk_policy.json

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-unity-catalog-cmk"
  })
}

resource "aws_kms_alias" "unity_catalog" {
  name          = "alias/${var.resource_prefix}-unity-catalog"
  target_key_id = aws_kms_key.unity_catalog.key_id
}

################################################################################
# KMS Key Policy (shared across all CMKs)
################################################################################

data "aws_iam_policy_document" "cmk_policy" {
  # Allow account root full access
  statement {
    sid    = "EnableRootAccess"
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
    actions   = ["kms:*"]
    resources = ["*"]
  }

  # Allow Databricks to use the key
  statement {
    sid    = "AllowDatabricks"
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.databricks_account_principal}:root"]
    }
    actions = [
      "kms:Encrypt",
      "kms:Decrypt",
      "kms:ReEncrypt*",
      "kms:GenerateDataKey*",
      "kms:DescribeKey",
    ]
    resources = ["*"]
  }

  # Allow Databricks to create grants
  statement {
    sid    = "AllowDatabricksGrants"
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.databricks_account_principal}:root"]
    }
    actions = [
      "kms:CreateGrant",
      "kms:ListGrants",
      "kms:RevokeGrant",
    ]
    resources = ["*"]
    condition {
      test     = "Bool"
      variable = "kms:GrantIsForAWSResource"
      values   = ["true"]
    }
  }
}

################################################################################
# Databricks MWS CMK Configurations
################################################################################

resource "databricks_mws_customer_managed_keys" "workspace_storage" {
  provider   = databricks.mws
  account_id = var.databricks_account_id

  aws_key_info {
    key_arn   = aws_kms_key.workspace_storage.arn
    key_alias = aws_kms_alias.workspace_storage.name
  }

  use_cases = ["STORAGE"]
}

resource "databricks_mws_customer_managed_keys" "managed_services" {
  provider   = databricks.mws
  account_id = var.databricks_account_id

  aws_key_info {
    key_arn   = aws_kms_key.managed_services.arn
    key_alias = aws_kms_alias.managed_services.name
  }

  use_cases = ["MANAGED_SERVICES"]
}
