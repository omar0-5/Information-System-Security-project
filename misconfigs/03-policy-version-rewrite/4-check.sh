# Row 3 (Policy-version rewrite, RBAC) · Step 4: Check again
echo "== Row 3 · Check again =="   # print the step header

as dev-media iam create-policy-version --policy-arn $PARN --policy-document file:///tmp/allow-all.json --set-as-default   # excessive action: try to rewrite its own policy again (expected: AccessDenied)
as dev-media s3api get-object --bucket oob-media-uploads --key post-001.jpg /tmp/x   # needed action: read its own media bucket under v1 (expected: allowed, prints the object details)
