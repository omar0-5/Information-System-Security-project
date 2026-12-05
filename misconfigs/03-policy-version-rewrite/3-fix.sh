# Row 3 (Policy-version rewrite, RBAC) · Step 3: Fix
echo "== Row 3 · Fix =="   # print the step header

adm iam set-default-policy-version --policy-arn $PARN --version-id v1   # make the safe v1 the default (active) version again
adm iam delete-policy-version     --policy-arn $PARN --version-id v2   # delete the allow-everything v2
adm iam delete-user-policy --user-name dev-media --policy-name self-edit   # remove dev-media's permission to edit policy versions

sleep 10   # LocalStack reuses recent allow/deny decisions for a few seconds; wait 10 s so the check step sees the new policy, not a cached "allowed"
