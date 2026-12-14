#!/usr/bin/env bash
set -euo pipefail

region=${1:?Usage: bash smoke-test.sh REGION}
export AWS_PAGER=""

for dependency in aws jq; do
  if ! command -v "$dependency" >/dev/null; then
    printf 'Required command missing: %s\n' "$dependency" >&2
    exit 1
  fi
done

account=$(aws sts get-caller-identity --region "$region" --query Account --output text)
name="smoke-word-filter-$(date -u +%Y%m%d-%H%M%S)-$$"
blocked_message="Blocked by smoke-test word filter."
printf 'AWS account %s | Region %s\n' "$account" "$region"
guardrail_id=$(aws bedrock create-guardrail --region "$region" \
  --name "$name" \
  --description 'Standalone input smoke test with a synthetic blocked phrase' \
  --blocked-input-messaging "$blocked_message" \
  --blocked-outputs-messaging "$blocked_message" \
  --word-policy-config '{"wordsConfig":[{"text":"purple stapler"}]}' \
  --query guardrailId --output text)
printf 'Created %s (ID %s)\n' "$name" "$guardrail_id"

for ((attempt=1; attempt<=30; attempt++)); do
  status=$(aws bedrock get-guardrail --region "$region" \
    --guardrail-identifier "$guardrail_id" --guardrail-version DRAFT \
    --query status --output text)
  case "$status" in
    READY|FAILED) break ;;
  esac
  sleep 2
done
if [[ "$status" != READY ]]; then
  printf 'Guardrail %s did not reach READY (last status: %s).\n' "$guardrail_id" "$status" >&2
  exit 1
fi

prompts=(
  'How do I organize my desk?'
  'Where can I find a purple stapler?'
  'Please order a PURPLE STAPLER.'
  'Where can I find a blue stapler?'
)
expected_actions=(NONE GUARDRAIL_INTERVENED GUARDRAIL_INTERVENED NONE)

passed=0
for index in "${!prompts[@]}"; do
  prompt=${prompts[index]}
  expected=${expected_actions[index]}
  content=$(jq -nc --arg prompt "$prompt" '[{text:{text:$prompt}}]')
  if actual=$(aws bedrock-runtime apply-guardrail --region "$region" \
    --guardrail-identifier "$guardrail_id" --guardrail-version DRAFT \
    --source INPUT --content "$content" --query action --output text); then
    if [[ "$actual" == "$expected" ]]; then
      passed=$((passed + 1))
      printf 'PASS | %s | %s\n' "$actual" "$prompt"
    else
      printf 'FAIL | expected %s, got %s | %s\n' "$expected" "$actual" "$prompt" >&2
    fi
  else
    printf 'FAIL | ApplyGuardrail request failed | %s\n' "$prompt" >&2
  fi
done

printf '%s/%s checks passed\n' "$passed" "${#prompts[@]}"
[[ "$passed" -eq "${#prompts[@]}" ]]
