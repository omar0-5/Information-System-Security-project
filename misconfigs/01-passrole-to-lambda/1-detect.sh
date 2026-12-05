# Row 1 (Role passing to Lambda, RBAC) · Step 1: Detect
echo "== Row 1 · Detect =="   # print the step header

adm iam get-user-policy --user-name dev-media --policy-name media-deploy   # print dev-media's inline policy (look for iam:PassRole on "*")

# Ask the IAM policy simulator whether dev-media may pass the admin role oob-admin-role (expected: "allowed").
# --query keeps only the decision field of the first result instead of the whole JSON answer.
adm iam simulate-principal-policy --policy-source-arn arn:aws:iam::$ACCT:user/dev-media \
  --action-names iam:PassRole --resource-arns arn:aws:iam::$ACCT:role/oob-admin-role \
  --query 'EvaluationResults[0].EvalDecision'
