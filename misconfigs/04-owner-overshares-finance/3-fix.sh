# Row 4 (Owner over-shares finance, DAC) · Step 3: Fix
echo "== Row 4 · Fix =="   # print the step header

as finance-accountant s3api put-bucket-policy --bucket oob-finance --policy file:///tmp/share-narrow.json   # the owner replaces the policy with one limited to oob-finance/shared/*

# No "sleep 10" in this row: a bucket-policy change takes effect at once, so no wait is needed.
