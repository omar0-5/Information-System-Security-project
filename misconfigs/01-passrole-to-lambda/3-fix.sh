# Row 1 (Role passing to Lambda, RBAC) · Step 3: Fix
echo "== Row 1 · Fix =="   # print the step header

pol passrole-fixed <<EOF   # write the fixed policy to /tmp/passrole-fixed.json: iam:PassRole only on the low-privilege role lambda-deploy ($ACCT is filled in)
{"Version":"2012-10-17","Statement":[
 {"Effect":"Allow","Action":["lambda:CreateFunction","lambda:InvokeFunction"],"Resource":"*"},
 {"Effect":"Allow","Action":"iam:PassRole","Resource":"arn:aws:iam::$ACCT:role/lambda-deploy"}]}
EOF
adm iam put-user-policy --user-name dev-media --policy-name media-deploy --policy-document file:///tmp/passrole-fixed.json   # replace dev-media's media-deploy policy with the fixed one (same name = overwrite)
adm lambda delete-function --function-name fn-escalate   # delete the function that runs as the admin role

sleep 10   # LocalStack reuses recent allow/deny decisions for a few seconds; wait 10 s so the check step sees the new policy, not a cached "allowed"
