# Row 2 (Group self-join, RBAC) · Step 1: Detect
echo "== Row 2 · Detect =="   # print the step header

# Ask the IAM policy simulator whether intern-data may add a user to the admins group oob-admins (expected: "allowed").
# --query keeps only the decision field of the first result instead of the whole JSON answer.
adm iam simulate-principal-policy --policy-source-arn arn:aws:iam::$ACCT:user/intern-data \
  --action-names iam:AddUserToGroup --resource-arns arn:aws:iam::$ACCT:group/oob-admins \
  --query 'EvaluationResults[0].EvalDecision'
