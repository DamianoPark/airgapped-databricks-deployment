################################################################################
# Frontend Service-Direct VPC Endpoint
################################################################################

resource "aws_vpc_endpoint" "frontend" {
  vpc_id              = module.vpc.vpc_id
  service_name        = local.vpce_service.frontend
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = false # DNS managed by Route 53 PHZ

  subnet_ids         = aws_subnet.privatelink[*].id
  security_group_ids = [aws_security_group.privatelink.id]

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-frontend-endpoint"
  })
}

################################################################################
# Databricks MWS VPC Endpoint Registration (Frontend)
################################################################################

resource "databricks_mws_vpc_endpoint" "frontend" {
  provider = databricks.mws

  account_id          = var.databricks_account_id
  aws_vpc_endpoint_id = aws_vpc_endpoint.frontend.id
  vpc_endpoint_name   = "${var.resource_prefix}-frontend-vpce"
  region              = var.region
}

################################################################################
# Route 53 Private Hosted Zone: Control Plane Domain
################################################################################

resource "aws_route53_zone" "databricks_cp" {
  name = local.databricks_control_plane_domain

  vpc {
    vpc_id = module.vpc.vpc_id
  }

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-databricks-cp-phz"
  })

  lifecycle {
    ignore_changes = [vpc] # Additional VPC associations managed separately
  }
}

resource "aws_route53_record" "databricks_cp" {
  zone_id = aws_route53_zone.databricks_cp.zone_id
  name    = local.databricks_control_plane_domain
  type    = "A"

  alias {
    name                   = aws_vpc_endpoint.frontend.dns_entry[0].dns_name
    zone_id                = aws_vpc_endpoint.frontend.dns_entry[0].hosted_zone_id
    evaluate_target_health = true
  }
}

# Wildcard for workspace-specific subdomains
resource "aws_route53_record" "databricks_cp_wildcard" {
  zone_id = aws_route53_zone.databricks_cp.zone_id
  name    = "*.${local.databricks_control_plane_domain}"
  type    = "A"

  alias {
    name                   = aws_vpc_endpoint.frontend.dns_entry[0].dns_name
    zone_id                = aws_vpc_endpoint.frontend.dns_entry[0].hosted_zone_id
    evaluate_target_health = true
  }
}

################################################################################
# Route 53 Private Hosted Zone: SCC Relay Domain
################################################################################

resource "aws_route53_zone" "scc_relay" {
  name = local.scc_relay_domain

  vpc {
    vpc_id = module.vpc.vpc_id
  }

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-scc-relay-phz"
  })

  lifecycle {
    ignore_changes = [vpc]
  }
}

resource "aws_route53_record" "scc_relay" {
  zone_id = aws_route53_zone.scc_relay.zone_id
  name    = local.scc_relay_domain
  type    = "A"

  alias {
    name                   = aws_vpc_endpoint.relay.dns_entry[0].dns_name
    zone_id                = aws_vpc_endpoint.relay.dns_entry[0].hosted_zone_id
    evaluate_target_health = true
  }
}

################################################################################
# Private Access Settings (PAS) - Enforce Private Link Only
################################################################################

resource "databricks_mws_private_access_settings" "this" {
  provider = databricks.mws

  account_id             = var.databricks_account_id
  private_access_settings_name = "${var.resource_prefix}-pas"
  region                 = var.region

  public_access_enabled  = false
  private_access_level   = "ACCOUNT"

  allowed_vpc_endpoint_ids = [
    databricks_mws_vpc_endpoint.frontend.vpc_endpoint_id,
  ]
}
