#!/bin/bash
set -euo pipefail

echo "========================================="
echo " 사전 배포 검증 스크립트"
echo "========================================="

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

# 1. Terraform 버전 확인
echo ""
echo "--- 도구 확인 ---"
check "Terraform 설치됨" command -v terraform
if command -v terraform &>/dev/null; then
  TF_VER=$(terraform version -json 2>/dev/null | jq -r '.terraform_version // empty' 2>/dev/null || terraform version | head -1)
  echo "  → Terraform 버전: $TF_VER"
fi

# 2. AWS CLI 확인
check "AWS CLI 설치됨" command -v aws
if command -v aws &>/dev/null; then
  echo "  → AWS CLI 버전: $(aws --version 2>&1)"
fi

# 3. AWS 자격증명 확인
echo ""
echo "--- AWS 자격증명 ---"
check "AWS_ACCESS_KEY_ID 설정됨" test -n "${AWS_ACCESS_KEY_ID:-}"
check "AWS_SECRET_ACCESS_KEY 설정됨" test -n "${AWS_SECRET_ACCESS_KEY:-}"

if [ -n "${AWS_ACCESS_KEY_ID:-}" ]; then
  check "AWS STS GetCallerIdentity 성공" aws sts get-caller-identity --region ap-northeast-2
  if aws sts get-caller-identity --region ap-northeast-2 &>/dev/null; then
    ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text --region ap-northeast-2)
    echo "  → AWS Account ID: $ACCOUNT_ID"
  fi
fi

# 4. Databricks 자격증명 확인
echo ""
echo "--- Databricks 자격증명 ---"
check "DATABRICKS_CLIENT_ID 설정됨" test -n "${DATABRICKS_CLIENT_ID:-}"
check "DATABRICKS_CLIENT_SECRET 설정됨" test -n "${DATABRICKS_CLIENT_SECRET:-}"

# 5. jq 설치 확인
echo ""
echo "--- 추가 도구 ---"
check "jq 설치됨" command -v jq

# 결과 요약
echo ""
echo "========================================="
echo " 결과: PASS=$PASS, FAIL=$FAIL"
echo "========================================="

if [ "$FAIL" -gt 0 ]; then
  echo "⚠ 실패 항목을 해결한 후 배포를 진행하세요."
  exit 1
else
  echo "모든 사전 검증을 통과했습니다. 배포를 진행할 수 있습니다."
fi
