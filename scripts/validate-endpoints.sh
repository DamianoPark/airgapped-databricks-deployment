#!/bin/bash
set -euo pipefail

echo "========================================="
echo " VPC Endpoint / DNS 검증 스크립트"
echo " (Bastion Host에서 실행)"
echo "========================================="

WORKSPACE_URL="${1:-}"
if [ -z "$WORKSPACE_URL" ]; then
  echo "사용법: $0 <workspace-url>"
  echo "예시: $0 https://dbc-xxxxx.seoul.cloud.databricks.com"
  exit 1
fi

# URL에서 호스트 추출
WORKSPACE_HOST=$(echo "$WORKSPACE_URL" | sed 's|https://||' | sed 's|/.*||')

PASS=0
FAIL=0

check() {
  local name="$1"
  shift
  if "$@" &>/dev/null; then
    echo "[PASS] $name"
    ((PASS++))
  else
    echo "[FAIL] $name"
    ((FAIL++))
  fi
}

# 1. DNS 확인
echo ""
echo "--- DNS 해석 확인 ---"

echo "  Workspace 도메인: $WORKSPACE_HOST"
RESOLVED_IP=$(dig +short "$WORKSPACE_HOST" 2>/dev/null | head -1 || nslookup "$WORKSPACE_HOST" 2>/dev/null | grep -A1 "Name:" | grep "Address" | awk '{print $2}' | head -1)
if [ -n "$RESOLVED_IP" ]; then
  echo "  → 해석된 IP: $RESOLVED_IP"
  if [[ "$RESOLVED_IP" == 10.* ]]; then
    echo "[PASS] 프라이빗 IP로 해석됨 (Private Link 활성)"
    ((PASS++))
  else
    echo "[WARN] 퍼블릭 IP로 해석됨 - Route 53 PHZ 확인 필요"
    ((FAIL++))
  fi
else
  echo "[FAIL] DNS 해석 실패"
  ((FAIL++))
fi

echo ""
echo "  Control Plane 도메인: seoul.cloud.databricks.com"
CP_IP=$(dig +short seoul.cloud.databricks.com 2>/dev/null | head -1 || echo "")
if [ -n "$CP_IP" ]; then
  echo "  → 해석된 IP: $CP_IP"
  check "Control Plane DNS 프라이빗 IP" test "$(echo "$CP_IP" | grep -c '^10\.')" -gt 0
else
  echo "[FAIL] Control Plane DNS 해석 실패"
  ((FAIL++))
fi

echo ""
echo "  SCC Relay 도메인: tunnel.ap-northeast-2.cloud.databricks.com"
RELAY_IP=$(dig +short tunnel.ap-northeast-2.cloud.databricks.com 2>/dev/null | head -1 || echo "")
if [ -n "$RELAY_IP" ]; then
  echo "  → 해석된 IP: $RELAY_IP"
  check "SCC Relay DNS 프라이빗 IP" test "$(echo "$RELAY_IP" | grep -c '^10\.')" -gt 0
else
  echo "[FAIL] SCC Relay DNS 해석 실패"
  ((FAIL++))
fi

# 2. HTTPS 연결 확인
echo ""
echo "--- HTTPS 연결 확인 ---"

check "Workspace HTTPS 연결" curl -sf -o /dev/null -w "%{http_code}" --connect-timeout 10 "https://${WORKSPACE_HOST}/api/2.0/clusters/list" -H "Authorization: Bearer dummy" 2>/dev/null | grep -qE "^(401|403)"

# 실제 API 호출 (토큰이 있는 경우)
if [ -n "${DATABRICKS_TOKEN:-}" ]; then
  echo ""
  echo "--- API 호출 확인 ---"
  HTTP_CODE=$(curl -sf -o /dev/null -w "%{http_code}" --connect-timeout 10 \
    "https://${WORKSPACE_HOST}/api/2.0/clusters/list" \
    -H "Authorization: Bearer ${DATABRICKS_TOKEN}" 2>/dev/null || echo "000")
  if [ "$HTTP_CODE" = "200" ]; then
    echo "[PASS] API 호출 성공 (HTTP $HTTP_CODE)"
    ((PASS++))
  else
    echo "[INFO] API 응답 코드: $HTTP_CODE (토큰 또는 권한 확인 필요)"
  fi
fi

# 3. VPC Endpoint 상태 확인 (AWS CLI가 있는 경우)
if command -v aws &>/dev/null; then
  echo ""
  echo "--- VPC Endpoint 상태 ---"
  aws ec2 describe-vpc-endpoints \
    --region ap-northeast-2 \
    --query "VpcEndpoints[].{ID:VpcEndpointId,Service:ServiceName,State:State}" \
    --output table 2>/dev/null || echo "[INFO] VPC Endpoint 조회 실패 (IAM 권한 확인)"
fi

# 결과 요약
echo ""
echo "========================================="
echo " 결과: PASS=$PASS, FAIL=$FAIL"
echo "========================================="

if [ "$FAIL" -gt 0 ]; then
  echo "실패 항목을 확인하세요."
  exit 1
else
  echo "모든 검증을 통과했습니다."
fi
