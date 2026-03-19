# 배포 가이드: 폐쇄망 Databricks 워크스페이스 (ap-northeast-2)

## 1. 사전 준비

### 1.1 필수 도구
- Terraform >= 1.3
- AWS CLI v2
- jq

### 1.2 자격증명 설정
```bash
# AWS
export AWS_ACCESS_KEY_ID="..."
export AWS_SECRET_ACCESS_KEY="..."
export AWS_DEFAULT_REGION="ap-northeast-2"

# Databricks (Account-level Service Principal)
export DATABRICKS_CLIENT_ID="..."
export DATABRICKS_CLIENT_SECRET="..."
```

### 1.3 사전 검증
```bash
./scripts/pre-deploy-check.sh
```

## 2. 변수 설정

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

`terraform.tfvars` 파일을 편집하여 필요한 값을 설정합니다.

### 주요 변수

| 변수 | 설명 | 기본값 |
|------|------|--------|
| `resource_prefix` | 리소스 이름 접두사 | `db-airgap` |
| `databricks_account_id` | Databricks Account ID | (설정 필요) |
| `bastion_key_name` | SSH 키 페어 이름 | (빈 값 = SSM만 사용) |
| `bastion_allowed_cidrs` | SSH 접근 허용 IP | (빈 값 = SSH 비활성화) |

## 3. 배포

### 3.1 초기화
```bash
terraform init
```

### 3.2 검증
```bash
terraform validate
```

### 3.3 계획 확인
```bash
terraform plan -out=tfplan
```

계획에서 확인할 리소스 (~30개):
- VPC + 서브넷 (compute 2, privatelink 2, bastion 1)
- 보안그룹 3개 (compute, privatelink, bastion)
- VPC Endpoint 6개 (S3, STS, Kinesis, Workspace, Relay, Frontend)
- Route 53 PHZ 2개 + 레코드 3개
- KMS 키 3개
- IAM 역할 3개 (cross-account, UC, bastion)
- S3 버킷 2개
- Databricks MWS 리소스 (credentials, storage, network, PAS, CMKs, workspace)
- Bastion EC2 인스턴스

### 3.4 적용
```bash
terraform apply tfplan
```

배포 소요 시간: 약 15-25분 (워크스페이스 프로비저닝이 가장 오래 걸림)

## 4. 배포 후 검증

### 4.1 Bastion 접속
```bash
# SSM (권장)
aws ssm start-session --target $(terraform output -raw bastion_instance_id)

# SSH (키 설정 시)
ssh -i ~/.ssh/your-key.pem ec2-user@$(terraform output -raw bastion_public_ip)
```

### 4.2 Endpoint 검증 (Bastion에서)
```bash
# DNS 확인
nslookup seoul.cloud.databricks.com
# → 10.x.x.x (프라이빗 IP)

nslookup tunnel.ap-northeast-2.cloud.databricks.com
# → 10.x.x.x (프라이빗 IP)

# 스크립트 실행
./scripts/validate-endpoints.sh https://<workspace-url>
```

### 4.3 폐쇄 확인
퍼블릭 인터넷(VPN 끊은 상태)에서:
```bash
curl https://<workspace-url>
# → 연결 불가 확인
```

## 5. 삭제

```bash
terraform destroy
```

주의: `force_destroy = true` 설정으로 S3 버킷이 내용물과 함께 삭제됩니다.

## 6. 문제 해결

[troubleshooting.md](troubleshooting.md) 참조.
