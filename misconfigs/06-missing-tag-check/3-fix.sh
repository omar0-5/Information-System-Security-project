# Row 6 (Missing tag check, ABAC) · Step 3: Fix
echo "== Row 6 · Fix =="   # print the step header

pol abac-fixed <<'EOF'   # write the fixed policy to /tmp/abac-fixed.json: StringEquals (tags must match) + a Null Deny for objects with no department tag
{"Version":"2012-10-17","Statement":[
 {"Effect":"Allow","Action":"s3:GetObject","Resource":"arn:aws:s3:::oob-shared/*",
  "Condition":{"StringEquals":{"s3:ExistingObjectTag/department":"${aws:PrincipalTag/department}"}}},
 {"Effect":"Deny","Action":"s3:GetObject","Resource":"arn:aws:s3:::oob-shared/*",
  "Condition":{"Null":{"s3:ExistingObjectTag/department":"true"}}}]}
EOF
adm iam put-group-policy --group-name all-staff --policy-name department-access --policy-document file:///tmp/abac-fixed.json   # replace the all-staff group policy with the fixed one
# Give the untagged file its missing tag department=media, so the owner department can read it again.
adm s3api put-object-tagging --bucket oob-shared --key media/unreleased-campaign.pdf \
  --tagging 'TagSet=[{Key=department,Value=media}]'

sleep 10   # LocalStack reuses recent allow/deny decisions for a few seconds; wait 10 s so the check step sees the new policy, not a cached "allowed"
