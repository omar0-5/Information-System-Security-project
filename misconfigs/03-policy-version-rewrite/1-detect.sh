# Row 3 (Policy-version rewrite, RBAC) · Step 1: Detect
echo "== Row 3 · Detect =="   # print the step header

adm iam list-user-policies --user-name dev-media   # list dev-media's inline policies: a non-IAM user should not have "self-edit"
adm iam get-user-policy --user-name dev-media --policy-name self-edit   # print self-edit: allows iam:CreatePolicyVersion + iam:SetDefaultPolicyVersion on media-policy
