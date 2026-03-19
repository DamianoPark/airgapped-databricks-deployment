# 배포 후 검증 체크리스트

## 1. 인프라 검증

- [ ] VPC 생성 확인 (`aws ec2 describe-vpcs --filters "Name=tag:Project,Values=db-airgap"`)
- [ ] 서브넷 5개 확인 (compute 2 + privatelink 2 + bastion 1)
- [ ] VPC Endpoint 6개 모두 `available` 상태
  ```bash
  aws ec2 describe-vpc-endpoints --query "VpcEndpoints[].{ID:VpcEndpointId,Service:ServiceName,State:State}" --output table
  ```
- [ ] Route 53 PHZ 2개 생성 확인
- [ ] KMS 키 3개 활성 상태
- [ ] S3 버킷 2개 (public access 차단 확인)

## 2. DNS 검증 (Bastion에서 실행)

- [ ] `nslookup seoul.cloud.databricks.com` → 10.x.x.x (프라이빗 IP)
- [ ] `nslookup *.seoul.cloud.databricks.com` → 10.x.x.x
- [ ] `nslookup tunnel.ap-northeast-2.cloud.databricks.com` → 10.x.x.x

## 3. 연결 검증 (Bastion에서 실행)

- [ ] `curl -I https://<workspace-url>` → HTTP 응답 수신
- [ ] `curl https://<workspace-url>/api/2.0/clusters/list -H "Authorization: Bearer <token>"` → 200 OK

## 4. 폐쇄망 검증

- [ ] 퍼블릭 인터넷에서 workspace URL 접속 불가
- [ ] `public_access_enabled = false` 확인
  ```bash
  # Databricks API로 확인
  curl -s "https://accounts.cloud.databricks.com/api/2.0/accounts/<account-id>/private-access-settings" \
    -H "Authorization: Bearer <token>" | jq '.[] | {name, public_access_enabled}'
  ```

## 5. 기능 검증 (Bastion → Workspace)

- [ ] 워크스페이스 로그인 가능
- [ ] 클러스터 생성 성공
- [ ] 노트북 실행 성공
- [ ] Unity Catalog 접근 가능

## 6. 보안 검증

- [ ] S3 버킷 퍼블릭 액세스 차단
- [ ] KMS 키 자동 로테이션 활성화
- [ ] Bastion IMDSv2 강제
- [ ] 보안그룹 최소 권한 원칙 준수
