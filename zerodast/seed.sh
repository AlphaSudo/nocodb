#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${1:-http://localhost:8080}"
ADMIN_EMAIL="${ADMIN_EMAIL:-admin@zerodast.local}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-Admin123!}"

echo "Waiting for NocoDB to be ready..."
for i in $(seq 1 30); do
  if curl -sf "${BASE_URL}/api/v1/health" >/dev/null 2>&1 || curl -sf "${BASE_URL}/" >/dev/null 2>&1; then
    echo "NocoDB is ready"
    break
  fi
  sleep 2
done

echo "Creating admin user via signup..."
SIGNUP_RESPONSE=$(curl -sS -w "\n%{http_code}" "${BASE_URL}/api/v1/auth/user/signup" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"${ADMIN_EMAIL}\",\"password\":\"${ADMIN_PASSWORD}\"}" 2>&1) || true

HTTP_CODE=$(echo "$SIGNUP_RESPONSE" | tail -1)
BODY=$(echo "$SIGNUP_RESPONSE" | sed '$d')

if [[ "$HTTP_CODE" == "200" ]] || [[ "$HTTP_CODE" == "201" ]]; then
  echo "Admin user created successfully"
elif echo "$BODY" | grep -qi "already registered\|already exist\|duplicate"; then
  echo "Admin user already exists, continuing"
else
  echo "Signup response (${HTTP_CODE}): ${BODY}"
  echo "Continuing anyway -- user may already exist"
fi

echo "Verifying signin works..."
SIGNIN_RESPONSE=$(curl -sS "${BASE_URL}/api/v1/auth/user/signin" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"${ADMIN_EMAIL}\",\"password\":\"${ADMIN_PASSWORD}\"}")

if echo "$SIGNIN_RESPONSE" | grep -q "token"; then
  echo "Signin verified -- auth token obtained"
else
  echo "WARNING: signin response did not contain token: ${SIGNIN_RESPONSE}"
fi
