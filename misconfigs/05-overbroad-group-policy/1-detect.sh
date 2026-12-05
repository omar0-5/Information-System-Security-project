# Row 5 (Over-broad group policy, RBAC) · Step 1: Detect
echo "== Row 5 · Detect =="   # print the step header

# Ask the IAM policy simulator whether dev-backend may delete in production (expected: both actions "allowed").
# The simulator changes nothing, unlike a real delete. --query keeps only the action name and decision
# of every result, and --output table prints them as a small table.
adm iam simulate-principal-policy --policy-source-arn arn:aws:iam::$ACCT:user/dev-backend \
  --action-names s3:DeleteObject s3:DeleteBucket \
  --resource-arns arn:aws:s3:::oob-prod-photos/a.jpg \
  --query 'EvaluationResults[].[EvalActionName,EvalDecision]' --output table
