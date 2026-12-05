# Row 6 (Missing tag check, ABAC) · Step 4: Check again
echo "== Row 6 · Check again =="   # print the step header

as finance-analyst s3api get-object --bucket oob-shared --key media/unreleased-campaign.pdf /tmp/x   # excessive action: finance reads Media's file (expected: AccessDenied)
as media-editor s3api get-object --bucket oob-shared --key media/unreleased-campaign.pdf /tmp/x   # needed action: Media (the owner department) reads it (expected: allowed)
as finance-analyst s3api get-object --bucket oob-shared --key finance/payroll.csv /tmp/x   # needed action: finance reads its own department's file (expected: allowed)
as finance-analyst s3api get-object --bucket oob-shared --key media/post-123.jpg /tmp/x   # control: finance reads a file tagged for Media (expected: AccessDenied; LocalStack wrongly allows it BEFORE the fix, so test it only here)
