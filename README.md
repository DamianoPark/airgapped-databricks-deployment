# Databricks Air-Gapped Workspace Deployment (ap-northeast-2)

한국 리전(ap-northeast-2)에 완전 폐쇄망(air-gapped) Databricks 워크스페이스를 Terraform으로 배포하는 프로젝트.

## 아키텍처

- **VPC**: Isolated 모드 (IGW/NAT 없음), 2 AZ (2a, 2c)
- **Backend Private Link**: S3, STS, Kinesis, Workspace REST API, SCC Relay VPC Endpoints
- **Frontend Private Link**: Service-Direct VPC Endpoint + Route 53 Private Hosted Zone
- **암호화**: KMS CMK 3개 (workspace storage, managed services, Unity Catalog)
- **접속**: Bastion Host (public subnet, SSM/SSH)

## 사전 필요사항

- Terraform >= 1.3
- AWS CLI 설정 (ap-northeast-2)
- Databricks Account 서비스 프린시펄 (Client ID / Secret)
- FE AWS 환경 (One ENV 연결)

## 배포 방법

```bash
# 1. 사전 검증
./scripts/pre-deploy-check.sh

# 2. 변수 설정
cd terraform
cp terraform.tfvars.example terraform.tfvars
# terraform.tfvars 편집

# 3. 배포
terraform init
terraform validate
terraform plan -out=tfplan
terraform apply tfplan

# 4. 검증 (bastion에서 실행)
../scripts/validate-endpoints.sh
```

## 디렉토리 구조

```
terraform/     - Terraform 코드
scripts/       - 배포/검증 스크립트
docs/          - 아키텍처 및 운영 문서
```

자세한 내용은 [docs/deployment-guide.md](docs/deployment-guide.md) 참조.
