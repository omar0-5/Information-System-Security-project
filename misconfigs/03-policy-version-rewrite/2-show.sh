# Row 3 (Policy-version rewrite, RBAC) · Step 2: Show
echo "== Row 3 · Show =="   # print the step header

as dev-media s3api get-object --bucket oob-finance --key reports/q3-bonuses.csv /tmp/x   # control test: with v1 of its policy dev-media cannot read finance (expected: AccessDenied)

as dev-media iam create-policy-version --policy-arn $PARN --policy-document file:///tmp/allow-all.json --set-as-default   # dev-media publishes v2 of media-policy ($PARN) = allow everything, and makes it the default
sleep 10   # wait 10 s so LocalStack stops using its cached "denied" decision for dev-media
as dev-media s3api get-object --bucket oob-finance --key reports/q3-bonuses.csv /tmp/x && cat /tmp/x   # download the bonuses file to /tmp/x; && runs cat only if the download worked (prints FLAG 3)
