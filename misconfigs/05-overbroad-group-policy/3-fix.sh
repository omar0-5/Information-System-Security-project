# Row 5 (Over-broad group policy, RBAC) · Step 3: Fix
echo "== Row 5 · Fix =="   # print the step header

pol dev-fixed <<'EOF'   # write the fixed policy to /tmp/dev-fixed.json: full access on dev, read-only on prod, explicit Deny on prod deletes/writes
{"Version":"2012-10-17","Statement":[
 {"Effect":"Allow","Action":"s3:*","Resource":["arn:aws:s3:::oob-dev-*","arn:aws:s3:::oob-dev-*/*"]},
 {"Effect":"Allow","Action":["s3:GetObject","s3:ListBucket"],"Resource":["arn:aws:s3:::oob-prod-*","arn:aws:s3:::oob-prod-*/*"]},
 {"Effect":"Deny","Action":["s3:DeleteObject","s3:DeleteBucket","s3:PutObject"],"Resource":["arn:aws:s3:::oob-prod-*","arn:aws:s3:::oob-prod-*/*"]}]}
EOF
adm iam put-group-policy --group-name eng-developers --policy-name developer --policy-document file:///tmp/dev-fixed.json   # replace the eng-developers group policy (an explicit Deny always beats an Allow)

sleep 10   # LocalStack reuses recent allow/deny decisions for a few seconds; wait 10 s so the check step sees the new policy, not a cached "allowed"
