################################################################################
# VPC (Isolated - No IGW, No NAT)
################################################################################

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = "${var.resource_prefix}-vpc"
  cidr = var.vpc_cidr
  azs  = var.availability_zones

  # Compute subnets (data plane) - isolated, no route to internet
  private_subnets      = var.compute_subnet_cidrs
  private_subnet_names = [for i, az in var.availability_zones : "${var.resource_prefix}-compute-${az}"]

  # No internet access
  enable_nat_gateway = false
  create_igw         = false

  # DNS settings (required for PrivateLink)
  enable_dns_hostnames = true
  enable_dns_support   = true

  # VPC Flow Logs
  enable_flow_log                      = true
  create_flow_log_cloudwatch_log_group = true
  create_flow_log_cloudwatch_iam_role  = true

  tags = local.tags
}

################################################################################
# PrivateLink Subnets (separate from compute for clean separation)
################################################################################

resource "aws_subnet" "privatelink" {
  count = length(var.availability_zones)

  vpc_id            = module.vpc.vpc_id
  cidr_block        = var.privatelink_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-privatelink-${var.availability_zones[count.index]}"
  })
}

################################################################################
# Security Group: Databricks Compute (Data Plane)
################################################################################

resource "aws_security_group" "compute" {
  name        = "${var.resource_prefix}-compute-sg"
  description = "Security group for Databricks compute nodes"
  vpc_id      = module.vpc.vpc_id

  # Inter-node: all TCP
  ingress {
    description = "All TCP from self"
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    self        = true
  }

  # Inter-node: all UDP
  ingress {
    description = "All UDP from self"
    from_port   = 0
    to_port     = 65535
    protocol    = "udp"
    self        = true
  }

  # Egress: all TCP to self (inter-node)
  egress {
    description = "All TCP to self"
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    self        = true
  }

  # Egress: all UDP to self (inter-node)
  egress {
    description = "All UDP to self"
    from_port   = 0
    to_port     = 65535
    protocol    = "udp"
    self        = true
  }

  # Egress: HTTPS to VPC (for VPC endpoints)
  egress {
    description = "HTTPS to VPC CIDR"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # Egress: S3 Gateway prefix list (added dynamically)
  egress {
    description     = "HTTPS to S3 Gateway"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    prefix_list_ids = [aws_vpc_endpoint.s3.prefix_list_id]
  }

  # Egress: SCC relay port
  egress {
    description = "SCC Relay"
    from_port   = 6666
    to_port     = 6666
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-compute-sg"
  })
}

################################################################################
# Security Group: PrivateLink Endpoints
################################################################################

resource "aws_security_group" "privatelink" {
  name        = "${var.resource_prefix}-privatelink-sg"
  description = "Security group for PrivateLink VPC Endpoints"
  vpc_id      = module.vpc.vpc_id

  # HTTPS from VPC
  ingress {
    description = "HTTPS from VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # SCC Relay from VPC
  ingress {
    description = "SCC Relay from VPC"
    from_port   = 6666
    to_port     = 6666
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # Databricks additional ports
  ingress {
    description = "Databricks port 2443"
    from_port   = 2443
    to_port     = 2443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  ingress {
    description = "Databricks port 5432"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  ingress {
    description = "Databricks ports 8443-8451"
    from_port   = 8443
    to_port     = 8451
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-privatelink-sg"
  })
}
