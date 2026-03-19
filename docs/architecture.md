# 아키텍처: 폐쇄망 Databricks 워크스페이스

## 네트워크 아키텍처

```
                    ┌─────────────────────────────────────────────────────────────┐
                    │                        VPC (10.0.0.0/16)                    │
                    │                                                             │
 사용자 ──SSH/SSM──►│  ┌──────────────────────┐                                   │
                    │  │ Bastion Subnet       │                                   │
                    │  │ 10.0.128.0/24 (2a)   │                                   │
                    │  │ [EC2 Bastion Host]   │                                   │
                    │  └──────────┬───────────┘                                   │
                    │             │ HTTPS (443)                                    │
                    │             ▼                                                │
                    │  ┌──────────────────────────────────────────┐                │
                    │  │ PrivateLink Subnets                      │                │
                    │  │ 10.0.64.0/24 (2a) + 10.0.65.0/24 (2c)  │                │
                    │  │                                          │                │
                    │  │ ┌─────────────┐  ┌──────────────────┐   │                │
                    │  │ │ Frontend    │  │ Backend           │   │                │
                    │  │ │ VPCE        │  │ Workspace VPCE   │   │                │
                    │  │ │ (Service-   │  │ SCC Relay VPCE   │   │                │
                    │  │ │  Direct)    │  │ STS VPCE         │   │                │
                    │  │ │             │  │ Kinesis VPCE     │   │                │
                    │  │ └──────┬──────┘  └────────┬─────────┘   │                │
                    │  └────────┼───────────────────┼─────────────┘                │
                    │           │                   │                              │
                    │           │    ┌──────────────┘                              │
                    │           │    │                                             │
                    │  ┌────────┼────┼────────────────────────────────────┐        │
                    │  │ Compute Subnets (Data Plane)                     │        │
                    │  │ 10.0.0.0/19 (2a) + 10.0.32.0/19 (2c)          │        │
                    │  │                                                 │        │
                    │  │  [Databricks Clusters / SQL Warehouses]         │        │
                    │  └─────────────────────────────────────────────────┘        │
                    │                                                             │
                    │  ┌─────────────────┐                                        │
                    │  │ S3 Gateway      │                                        │
                    │  │ Endpoint        │                                        │
                    │  └─────────────────┘                                        │
                    └─────────────────────────────────────────────────────────────┘
                                │                    │
                                ▼                    ▼
                    Databricks Control Plane     AWS Services
                    (seoul.cloud.databricks.com)  (S3, STS, Kinesis)
```

## VPC Endpoint 구성

| Endpoint | 타입 | 서비스 | Private DNS | 용도 |
|----------|------|--------|-------------|------|
| S3 | Gateway | com.amazonaws.ap-northeast-2.s3 | N/A | 데이터 저장소 접근 |
| STS | Interface | com.amazonaws.ap-northeast-2.sts | Yes | 인증 토큰 발급 |
| Kinesis | Interface | com.amazonaws.ap-northeast-2.kinesis-streams | Yes | 로그 스트리밍 |
| Workspace REST | Interface | vpce-svc-0babb9bde64f34d7e | No (R53) | Control Plane API |
| SCC Relay | Interface | vpce-svc-0dc0e98a5800db5c4 | No (R53) | 보안 터널 |
| Frontend | Interface | vpce-svc-0eda2860bd3ffdc62 | No (R53) | 웹 UI 접속 |

## DNS 해석 (Route 53 Private Hosted Zone)

| 도메인 | 해석 대상 | PHZ |
|--------|----------|-----|
| `seoul.cloud.databricks.com` | Frontend VPCE IP | Yes |
| `*.seoul.cloud.databricks.com` | Frontend VPCE IP | Yes |
| `tunnel.ap-northeast-2.cloud.databricks.com` | Relay VPCE IP | Yes |

## 암호화 (KMS CMK)

| 키 | 용도 |
|----|------|
| workspace-storage | Root S3 버킷 서버 측 암호화 |
| managed-services | 노트북, 시크릿 등 관리 서비스 데이터 암호화 |
| unity-catalog | Unity Catalog 데이터 암호화 |

## IAM 역할

| 역할 | Trust | 용도 |
|------|-------|------|
| cross-account-role | Databricks (414351767826) | 클러스터 관리, EC2/S3 접근 |
| uc-role | Databricks UC Master Role | Unity Catalog 데이터 접근 |
| bastion-role | EC2 서비스 | SSM Session Manager 접속 |

## 보안 그룹

| SG | Inbound | Outbound | 대상 |
|----|---------|----------|------|
| compute | TCP/UDP all (self) | TCP/UDP all (self), 443/6666 to VPC | Databricks 노드 |
| privatelink | 443,2443,5432,6666,8443-8451 from VPC | All | VPC Endpoints |
| bastion | 22 from allowed CIDRs | 443 to VPC + internet, 53 to VPC | Bastion Host |
