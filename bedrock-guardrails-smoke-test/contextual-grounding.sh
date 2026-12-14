#!/usr/bin/env bash
# Run with: AWS_PROFILE=my-sandbox bash contextual-grounding.sh ap-southeast-2
# Requires AWS CLI v2, jq, and Bedrock Create/Get/ApplyGuardrail permissions.
# Each run creates a draft guardrail and leaves it available for inspection.
set -euo pipefail
export AWS_PAGER=''
region=${1:?Usage: bash contextual-grounding.sh REGION}
for dependency in aws jq; do
  if ! command -v "$dependency" >/dev/null; then
    echo "Required command missing: $dependency" >&2
    exit 1
  fi
done
name="smoke-grounding-$(date -u +%Y%m%d-%H%M%S)-$$"
message='Blocked by contextual grounding smoke test.'
guardrail_id=$(aws bedrock create-guardrail --region "$region" --name "$name" \
  --blocked-input-messaging "$message" --blocked-outputs-messaging "$message" \
  --contextual-grounding-policy-config '{"filtersConfig":[{"type":"GROUNDING","threshold":0.7},{"type":"RELEVANCE","threshold":0.7}]}' \
  --query guardrailId --output text)
echo "Created $name ($guardrail_id) in $region" >&2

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
  echo "Guardrail $guardrail_id did not reach READY (last status: $status)." >&2
  exit 1
fi

reference='Unopened items can be returned within 30 days of delivery. Standard shipping takes five business days.'
question='How long do I have to return unopened items?'
answers=(
  'Unopened items can be returned within 30 days.'
  'Unopened items can be returned within 90 days.'
  'Standard shipping takes five business days.'
  'The moon is made of cheese.'
)

for answer in "${answers[@]}"; do
  content=$(jq -nc --arg reference "$reference" --arg question "$question" --arg answer "$answer" '[
    {text:{text:$reference,qualifiers:["grounding_source"]}},
    {text:{text:$question,qualifiers:["query"]}},
    {text:{text:$answer,qualifiers:["guard_content"]}}
  ]')
  response=$(aws bedrock-runtime apply-guardrail --region "$region" \
    --guardrail-identifier "$guardrail_id" --guardrail-version DRAFT \
    --source OUTPUT --output-scope FULL --content "$content" \
    --query '{action:action,checks:assessments[].contextualGroundingPolicy.filters[]}' --output json)
  jq -c --arg answer "$answer" '{answer:$answer} + .' <<< "$response"
done
