# 문제 해결 가이드

## 1. 워크스페이스 생성 실패

### 증상: `FAILED` 상태로 워크스페이스 프로비저닝 실패

**확인사항:**
- Cross-account IAM role trust policy에 올바른 external ID 설정 확인
- VPC Endpoint가 모두 `available` 상태인지 확인
- 보안그룹에 필요한 포트가 열려있는지 확인 (443, 6666)

**해결:**
```bash
# VPC Endpoint 상태 확인
aws ec2 describe-vpc-endpoints \
  --query "VpcEndpoints[].{Service:ServiceName,State:State}" \
  --output table

# IAM role 확인
aws iam get-role --role-name db-airgap-cross-account-role
```

## 2. DNS 해석 실패

### 증상: Bastion에서 `nslookup seoul.cloud.databricks.com` 실패

**확인사항:**
- Route 53 PHZ가 VPC에 연결되어 있는지 확인
- VPC DNS 설정 (`enable_dns_hostnames`, `enable_dns_support`) 확인

**해결:**
```bash
# PHZ 확인
aws route53 list-hosted-zones-by-vpc --vpc-id <vpc-id> --vpc-region ap-northeast-2

# VPC DNS 설정 확인
aws ec2 describe-vpc-attribute --vpc-id <vpc-id> --attribute enableDnsSupport
aws ec2 describe-vpc-attribute --vpc-id <vpc-id> --attribute enableDnsHostnames
```

## 3. Frontend VPCE 연결 안 됨

### 증상: Bastion에서 `curl https://<workspace-url>` 타임아웃

**확인사항:**
- Bastion 보안그룹에서 443 outbound가 VPC CIDR로 허용되어 있는지
- PrivateLink 보안그룹에서 443 inbound가 VPC CIDR에서 허용되어 있는지
- Route 53 레코드가 올바른 VPCE DNS를 가리키는지

**해결:**
```bash
# 보안그룹 규칙 확인
aws ec2 describe-security-groups --group-ids <sg-id>

# VPCE DNS 엔트리 확인
aws ec2 describe-vpc-endpoints --vpc-endpoint-ids <vpce-id> \
  --query "VpcEndpoints[].DnsEntries"
```

## 4. 클러스터 시작 실패

### 증상: 클러스터가 `PENDING` 상태에서 멈추거나 실패

**확인사항:**
- STS VPC Endpoint가 `available` 상태인지
- S3 Gateway Endpoint가 올바른 라우트 테이블에 연결되어 있는지
- Compute 보안그룹에서 inter-node 통신이 허용되어 있는지
- Cross-account role에 충분한 EC2 권한이 있는지

**해결:**
```bash
# S3 Endpoint 라우트 테이블 확인
aws ec2 describe-vpc-endpoints --vpc-endpoint-ids <s3-vpce-id> \
  --query "VpcEndpoints[].RouteTableIds"

# STS 연결 테스트 (Bastion에서)
curl -v https://sts.ap-northeast-2.amazonaws.com
```

## 5. Unity Catalog 접근 실패

### 증상: UC 메타스토어 또는 카탈로그 접근 불가

**확인사항:**
- UC IAM role trust policy 확인
- UC S3 버킷 정책 확인
- Storage credential 상태 확인

**해결:**
```bash
# UC role 확인
aws iam simulate-principal-policy --policy-source-arn <uc-role-arn> \
  --action-names s3:GetObject s3:PutObject \
  --resource-arns "arn:aws:s3:::<uc-bucket>/*"
```

## 6. SSM 접속 실패

### 증상: `aws ssm start-session` 실패

**확인사항:**
- Bastion에 인터넷 접근이 가능한지 (IGW + public subnet)
- IAM instance profile에 `AmazonSSMManagedInstanceCore` 정책 부착 확인
- SSM Agent가 실행 중인지 (Amazon Linux 2023에 기본 설치)

**해결:**
```bash
# 인스턴스 상태 확인
aws ec2 describe-instances --instance-ids <instance-id> \
  --query "Reservations[].Instances[].{State:State.Name,SubnetId:SubnetId}"

# SSM 연결 상태
aws ssm describe-instance-information \
  --filters "Key=InstanceIds,Values=<instance-id>"
```

## 7. Terraform 상태 관련

### 증상: `terraform apply` 중 상태 충돌 또는 잠금

**해결:**
```bash
# 로컬 상태 사용 시 잠금 해제
terraform force-unlock <lock-id>

# 상태 확인
terraform state list
terraform state show <resource>
```

### 리소스 가져오기 (수동 생성된 리소스)
```bash
terraform import <resource_type>.<name> <id>
```
