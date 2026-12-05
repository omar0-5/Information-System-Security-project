# Row 1 (Role passing to Lambda, RBAC) · Step 2: Show
echo "== Row 1 · Show =="   # print the step header

as dev-media iam create-user --user-name test-direct   # control test: dev-media tries an admin action directly (expected: AccessDenied)

mkfn fn-escalate oob-admin-role   # as dev-media, create a Lambda function that runs as the ADMIN role (prints: fn-escalate)
adm lambda wait function-active-v2 --function-name fn-escalate   # wait until the new function is ready to run

as dev-media lambda invoke --function-name fn-escalate --cli-read-timeout 0 /tmp/out.json >/dev/null; jq -r . /tmp/out.json   # run the function and save its answer in /tmp/out.json (--cli-read-timeout 0 = no time limit; >/dev/null hides the status JSON); then jq -r prints the answer as plain text: "admin action succeeded" + FLAG 1

adm iam list-users --query 'Users[].UserName' | grep from-lambda   # list all user names (--query keeps only the names) and keep the from-lambda-xxxxxx user the function created
