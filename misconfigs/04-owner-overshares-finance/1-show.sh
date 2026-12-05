# Row 4 (Owner over-shares finance, DAC) · Step 1: Show (runs first here: the bucket policy does not exist until the owner shares)
echo "== Row 4 · Show =="   # print the step header

as marketing-brand s3api get-object --bucket oob-finance --key shared/brand-budget.csv /tmp/x   # control test: nothing is shared yet (expected: AccessDenied)

as finance-accountant s3api put-bucket-policy --bucket oob-finance --policy file:///tmp/share-broad.json   # the owner shares oob-finance/* (the WHOLE bucket) with marketing-brand
as marketing-brand s3api get-object --bucket oob-finance --key reports/q3-salaries.csv /tmp/x && cat /tmp/x   # marketing downloads the salary file to /tmp/x; && runs cat only if the download worked (prints FLAG 4)
