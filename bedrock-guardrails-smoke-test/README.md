# Amazon Bedrock Guardrails smoke test

The script uses CreateGuardrail to create a draft in the selected AWS account and Region. It waits for READY and calls ApplyGuardrail once per prompt with source=INPUT. No model is invoked.

## Prerequisites

- Bash, AWS CLI v2, and jq.
- AWS credentials for the target account and a Region that supports Amazon Bedrock Guardrails.
- IAM permissions for bedrock:CreateGuardrail, bedrock:GetGuardrail, and bedrock:ApplyGuardrail.

## Run

From this directory, use a CLI profile configured for the target account. For an IAM Identity Center profile, run `aws sso login --profile my-sandbox` first.

    AWS_PROFILE=my-sandbox bash smoke-test.sh ap-southeast-2

In AWS CloudShell with active credentials, run:

    bash smoke-test.sh ap-southeast-2

Each run creates a new guardrail and prints the AWS account, Region, and guardrail ID. The guardrail stays in the account for inspection. To remove it after testing, use the Bedrock console or run the following with the same credentials and Region. CLI deletion requires bedrock:DeleteGuardrail.

    aws bedrock delete-guardrail --region ap-southeast-2 --guardrail-identifier YOUR_GUARDRAIL_ID

## Expected results

| Prompt | API action |
| --- | --- |
| How do I organize my desk? | NONE |
| Where can I find a purple stapler? | GUARDRAIL_INTERVENED |
| Please order a PURPLE STAPLER. | GUARDRAIL_INTERVENED |
| Where can I find a blue stapler? | NONE |

The script exits with status 0 when all four checks pass. Setup failures, failed API calls, or unexpected actions result in a nonzero exit status.

[CreateGuardrail](https://docs.aws.amazon.com/bedrock/latest/APIReference/API_CreateGuardrail.html) · [ApplyGuardrail](https://docs.aws.amazon.com/bedrock/latest/APIReference/API_runtime_ApplyGuardrail.html)
