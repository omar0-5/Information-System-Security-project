# Row 6 (Missing tag check, ABAC) · Step 2: Show
echo "== Row 6 · Show =="   # print the step header

as finance-analyst s3api get-object --bucket oob-shared --key media/unreleased-campaign.pdf /tmp/x && cat /tmp/x   # finance (department=finance) downloads Media's UNTAGGED file to /tmp/x; && runs cat only if the download worked (prints FLAG 6)
