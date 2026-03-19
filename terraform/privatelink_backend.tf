################################################################################
# S3 Gateway Endpoint
################################################################################

resource "aws_vpc_endpoint" "s3" {
  vpc_id       = module.vpc.vpc_id
  service_name = "com.amazonaws.${var.region}.s3"

  vpc_endpoint_type = "Gateway"
  route_table_ids   = module.vpc.private_route_table_ids

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-s3-endpoint"
  })
}

################################################################################
# STS Interface Endpoint
################################################################################

resource "aws_vpc_endpoint" "sts" {
  vpc_id              = module.vpc.vpc_id
  service_name        = "com.amazonaws.${var.region}.sts"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true

  subnet_ids         = aws_subnet.privatelink[*].id
  security_group_ids = [aws_security_group.privatelink.id]

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-sts-endpoint"
  })
}

################################################################################
# Kinesis Streams Interface Endpoint
################################################################################

resource "aws_vpc_endpoint" "kinesis" {
  vpc_id              = module.vpc.vpc_id
  service_name        = "com.amazonaws.${var.region}.kinesis-streams"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true

  subnet_ids         = aws_subnet.privatelink[*].id
  security_group_ids = [aws_security_group.privatelink.id]

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-kinesis-endpoint"
  })
}

################################################################################
# Databricks Workspace REST API Endpoint (Backend)
################################################################################

resource "aws_vpc_endpoint" "workspace" {
  vpc_id              = module.vpc.vpc_id
  service_name        = local.vpce_service.workspace
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = false # DNS managed by Route 53 PHZ

  subnet_ids         = aws_subnet.privatelink[*].id
  security_group_ids = [aws_security_group.privatelink.id]

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-workspace-endpoint"
  })
}

################################################################################
# Databricks SCC Relay Endpoint (Backend)
################################################################################

resource "aws_vpc_endpoint" "relay" {
  vpc_id              = module.vpc.vpc_id
  service_name        = local.vpce_service.relay
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = false # DNS managed by Route 53 PHZ

  subnet_ids         = aws_subnet.privatelink[*].id
  security_group_ids = [aws_security_group.privatelink.id]

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-relay-endpoint"
  })
}

################################################################################
# Databricks MWS VPC Endpoint Registration (Backend)
################################################################################

resource "databricks_mws_vpc_endpoint" "workspace" {
  provider = databricks.mws

  account_id          = var.databricks_account_id
  aws_vpc_endpoint_id = aws_vpc_endpoint.workspace.id
  vpc_endpoint_name   = "${var.resource_prefix}-workspace-vpce"
  region              = var.region
}

resource "databricks_mws_vpc_endpoint" "relay" {
  provider = databricks.mws

  account_id          = var.databricks_account_id
  aws_vpc_endpoint_id = aws_vpc_endpoint.relay.id
  vpc_endpoint_name   = "${var.resource_prefix}-relay-vpce"
  region              = var.region
}
