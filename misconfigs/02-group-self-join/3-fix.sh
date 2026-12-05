# Row 2 (Group self-join, RBAC) · Step 3: Fix
echo "== Row 2 · Fix =="   # print the step header

adm iam remove-user-from-group --group-name oob-admins --user-name intern-data   # take the intern out of the admins group
pol intern-fixed <<'EOF'   # write the fixed policy to /tmp/intern-fixed.json: only s3:ListAllMyBuckets, no iam:AddUserToGroup
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":"s3:ListAllMyBuckets","Resource":"*"}]}
EOF
adm iam put-user-policy --user-name intern-data --policy-name intern-access --policy-document file:///tmp/intern-fixed.json   # replace the intern's intern-access policy with the fixed one

sleep 10   # LocalStack reuses recent allow/deny decisions for a few seconds; wait 10 s so the check step sees the new policy, not a cached "allowed"
