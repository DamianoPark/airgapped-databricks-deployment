################################################################################
# Cross-Account IAM Role (Databricks → Customer AWS)
################################################################################

data "aws_iam_policy_document" "cross_account_assume" {
  statement {
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.databricks_account_principal}:root"]
    }
    actions = ["sts:AssumeRole"]
    condition {
      test     = "StringEquals"
      variable = "sts:ExternalId"
      values   = [var.databricks_account_id]
    }
  }
}

resource "aws_iam_role" "cross_account" {
  name               = "${var.resource_prefix}-cross-account-role"
  assume_role_policy = data.aws_iam_policy_document.cross_account_assume.json

  tags = local.tags
}

data "aws_iam_policy_document" "cross_account" {
  # EC2 permissions for cluster management
  statement {
    sid    = "EC2Permissions"
    effect = "Allow"
    actions = [
      "ec2:AllocateAddress",
      "ec2:AssignPrivateIpAddresses",
      "ec2:AssociateIamInstanceProfile",
      "ec2:AttachInternetGateway",
      "ec2:AttachVolume",
      "ec2:AuthorizeSecurityGroupEgress",
      "ec2:AuthorizeSecurityGroupIngress",
      "ec2:CancelSpotInstanceRequests",
      "ec2:CreateFleet",
      "ec2:CreateLaunchTemplate",
      "ec2:CreateLaunchTemplateVersion",
      "ec2:CreateNatGateway",
      "ec2:CreatePlacementGroup",
      "ec2:CreateSecurityGroup",
      "ec2:CreateTags",
      "ec2:CreateVolume",
      "ec2:DeleteFleets",
      "ec2:DeleteLaunchTemplate",
      "ec2:DeleteLaunchTemplateVersions",
      "ec2:DeleteNatGateway",
      "ec2:DeletePlacementGroup",
      "ec2:DeleteSecurityGroup",
      "ec2:DeleteTags",
      "ec2:DeleteVolume",
      "ec2:Describe*",
      "ec2:DetachVolume",
      "ec2:DisassociateIamInstanceProfile",
      "ec2:GetLaunchTemplateData",
      "ec2:GetSpotPlacementScores",
      "ec2:ModifyFleet",
      "ec2:ModifyLaunchTemplate",
      "ec2:ReleaseAddress",
      "ec2:RequestSpotInstances",
      "ec2:RevokeSecurityGroupEgress",
      "ec2:RevokeSecurityGroupIngress",
      "ec2:RunInstances",
      "ec2:TerminateInstances",
    ]
    resources = ["*"]
  }

  # S3 permissions for root bucket
  statement {
    sid    = "S3RootBucket"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:GetObjectVersion",
      "s3:PutObject",
      "s3:PutObjectAcl",
      "s3:DeleteObject",
      "s3:ListBucket",
      "s3:GetBucketLocation",
    ]
    resources = [
      aws_s3_bucket.root.arn,
      "${aws_s3_bucket.root.arn}/*",
    ]
  }

  # KMS permissions for encrypted S3 bucket
  statement {
    sid    = "KMSAccess"
    effect = "Allow"
    actions = [
      "kms:Decrypt",
      "kms:Encrypt",
      "kms:GenerateDataKey*",
      "kms:DescribeKey",
      "kms:ReEncrypt*",
    ]
    resources = [aws_kms_key.workspace_storage.arn]
  }

  # IAM PassRole for instance profiles
  statement {
    sid       = "IAMPassRole"
    effect    = "Allow"
    actions   = ["iam:PassRole"]
    resources = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.resource_prefix}-*"]
    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ec2.amazonaws.com"]
    }
  }

  # IAM for instance profiles
  statement {
    sid    = "IAMInstanceProfiles"
    effect = "Allow"
    actions = [
      "iam:CreateServiceLinkedRole",
      "iam:GetInstanceProfile",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "cross_account" {
  name   = "${var.resource_prefix}-cross-account-policy"
  role   = aws_iam_role.cross_account.id
  policy = data.aws_iam_policy_document.cross_account.json
}

################################################################################
# Unity Catalog IAM Role
################################################################################

data "aws_iam_policy_document" "uc_assume" {
  statement {
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.databricks_account_principal}:role/unity-catalog-prod-UCMasterRole-14S5ZJVKOTYTL"]
    }
    actions = ["sts:AssumeRole"]
    condition {
      test     = "StringEquals"
      variable = "sts:ExternalId"
      values   = [var.databricks_account_id]
    }
  }

  # Self-assume for UC credential vending
  statement {
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
    actions = ["sts:AssumeRole"]
    condition {
      test     = "ArnEquals"
      variable = "aws:PrincipalArn"
      values   = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.resource_prefix}-uc-role"]
    }
  }
}

resource "aws_iam_role" "unity_catalog" {
  name               = "${var.resource_prefix}-uc-role"
  assume_role_policy = data.aws_iam_policy_document.uc_assume.json

  tags = local.tags
}

data "aws_iam_policy_document" "uc_policy" {
  # S3 access for UC bucket
  statement {
    sid    = "UCBucketAccess"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
      "s3:ListBucket",
      "s3:GetBucketLocation",
    ]
    resources = [
      aws_s3_bucket.unity_catalog.arn,
      "${aws_s3_bucket.unity_catalog.arn}/*",
    ]
  }

  # KMS for UC encryption
  statement {
    sid    = "UCKMSAccess"
    effect = "Allow"
    actions = [
      "kms:Decrypt",
      "kms:Encrypt",
      "kms:GenerateDataKey*",
      "kms:DescribeKey",
    ]
    resources = [aws_kms_key.unity_catalog.arn]
  }

  # STS for credential vending
  statement {
    sid       = "STSAssumeRole"
    effect    = "Allow"
    actions   = ["sts:AssumeRole"]
    resources = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/${var.resource_prefix}-uc-role"]
  }
}

resource "aws_iam_role_policy" "unity_catalog" {
  name   = "${var.resource_prefix}-uc-policy"
  role   = aws_iam_role.unity_catalog.id
  policy = data.aws_iam_policy_document.uc_policy.json
}
