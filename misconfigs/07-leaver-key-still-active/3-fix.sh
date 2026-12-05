# Row 7 (Leaver's account still active, Lifecycle) · Step 3: Fix
echo "== Row 7 · Fix =="   # print the step header

pol deny-all <<'EOF'   # write an explicit Deny-everything policy to /tmp/deny-all.json
{"Version":"2012-10-17","Statement":[{"Effect":"Deny","Action":"*","Resource":"*"}]}
EOF
adm iam put-user-policy --user-name ex-ads-analyst --policy-name leaver-deny-all --policy-document file:///tmp/deny-all.json   # attach it to the leaver (this is what blocks the account on LocalStack)
adm iam update-access-key --user-name ex-ads-analyst --access-key-id ${KEY[ex-ads-analyst]} --status Inactive   # set the leaver's key (ID kept by the setup in KEY[ex-ads-analyst]) to Inactive; delete the user later, after the retention period

sleep 10   # LocalStack reuses recent allow/deny decisions for a few seconds; wait 10 s so the check step sees the new policy, not a cached "allowed"
