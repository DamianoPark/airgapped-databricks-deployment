################################################################################
# Bastion Host - Public Subnet + IGW (Workspace Access Testing)
################################################################################

# Internet Gateway (for bastion subnet only)
resource "aws_internet_gateway" "bastion" {
  vpc_id = module.vpc.vpc_id

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-bastion-igw"
  })
}

# Public Subnet for Bastion
resource "aws_subnet" "bastion" {
  vpc_id                  = module.vpc.vpc_id
  cidr_block              = var.bastion_subnet_cidr
  availability_zone       = var.availability_zones[0]
  map_public_ip_on_launch = true

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-bastion-subnet"
  })
}

# Route Table for Bastion (with IGW route)
resource "aws_route_table" "bastion" {
  vpc_id = module.vpc.vpc_id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.bastion.id
  }

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-bastion-rt"
  })
}

resource "aws_route_table_association" "bastion" {
  subnet_id      = aws_subnet.bastion.id
  route_table_id = aws_route_table.bastion.id
}

################################################################################
# Bastion Security Group
################################################################################

resource "aws_security_group" "bastion" {
  name        = "${var.resource_prefix}-bastion-sg"
  description = "Security group for bastion host"
  vpc_id      = module.vpc.vpc_id

  # SSH from allowed CIDRs (optional)
  dynamic "ingress" {
    for_each = length(var.bastion_allowed_cidrs) > 0 ? [1] : []
    content {
      description = "SSH from allowed CIDRs"
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = var.bastion_allowed_cidrs
    }
  }

  # HTTPS to VPC (for PrivateLink endpoints)
  egress {
    description = "HTTPS to VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # HTTPS to internet (for SSM, package updates)
  egress {
    description = "HTTPS to internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # DNS
  egress {
    description = "DNS UDP"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "DNS TCP"
    from_port   = 53
    to_port     = 53
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-bastion-sg"
  })
}

################################################################################
# SSM IAM Role for Bastion
################################################################################

resource "aws_iam_role" "bastion" {
  name = "${var.resource_prefix}-bastion-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  tags = local.tags
}

resource "aws_iam_role_policy_attachment" "bastion_ssm" {
  role       = aws_iam_role.bastion.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "bastion" {
  name = "${var.resource_prefix}-bastion-profile"
  role = aws_iam_role.bastion.name
}

################################################################################
# Bastion EC2 Instance
################################################################################

resource "aws_instance" "bastion" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.bastion_instance_type
  subnet_id              = aws_subnet.bastion.id
  vpc_security_group_ids = [aws_security_group.bastion.id]
  iam_instance_profile   = aws_iam_instance_profile.bastion.name
  key_name               = var.bastion_key_name != "" ? var.bastion_key_name : null

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required" # IMDSv2 only
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 30
    encrypted   = true
  }

  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y bind-utils curl jq
  EOF

  tags = merge(local.tags, {
    Name = "${var.resource_prefix}-bastion"
  })
}

################################################################################
# Associate Route 53 PHZs with VPC (bastion can resolve Databricks DNS)
# Note: PHZs are already associated via their vpc block in privatelink_frontend.tf
# This is here for documentation - the VPC is the same VPC.
################################################################################
