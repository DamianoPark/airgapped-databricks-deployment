################################################################################
# General
################################################################################

variable "resource_prefix" {
  description = "모든 리소스 이름에 사용되는 접두사"
  type        = string
  default     = "db-airgap"
}

variable "region" {
  description = "AWS 리전"
  type        = string
  default     = "ap-northeast-2"
}

################################################################################
# Databricks Account
################################################################################

variable "databricks_account_id" {
  description = "Databricks Account ID"
  type        = string
  default     = "0d26daa6-5e44-4c97-a497-ef015f91254a"
}

################################################################################
# Network
################################################################################

variable "vpc_cidr" {
  description = "VPC CIDR 블록"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "사용할 가용 영역"
  type        = list(string)
  default     = ["ap-northeast-2a", "ap-northeast-2c"]
}

variable "compute_subnet_cidrs" {
  description = "Compute (데이터 플레인) 서브넷 CIDR"
  type        = list(string)
  default     = ["10.0.0.0/19", "10.0.32.0/19"]
}

variable "privatelink_subnet_cidrs" {
  description = "PrivateLink 서브넷 CIDR"
  type        = list(string)
  default     = ["10.0.64.0/24", "10.0.65.0/24"]
}

variable "bastion_subnet_cidr" {
  description = "Bastion Host public 서브넷 CIDR"
  type        = string
  default     = "10.0.128.0/24"
}

################################################################################
# Bastion
################################################################################

variable "bastion_instance_type" {
  description = "Bastion EC2 인스턴스 타입"
  type        = string
  default     = "t3.micro"
}

variable "bastion_key_name" {
  description = "Bastion SSH 키 페어 이름 (빈 값이면 SSH 비활성화, SSM만 사용)"
  type        = string
  default     = ""
}

variable "bastion_allowed_cidrs" {
  description = "Bastion SSH 접근 허용 CIDR 목록"
  type        = list(string)
  default     = []
}

################################################################################
# Tags
################################################################################

variable "tags" {
  description = "모든 리소스에 적용할 추가 태그"
  type        = map(string)
  default     = {}
}
