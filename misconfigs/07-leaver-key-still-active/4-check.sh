# Row 7 (Leaver's account still active, Lifecycle) · Step 4: Check again
echo "== Row 7 · Check again =="   # print the step header

as ex-ads-analyst s3api get-object --bucket oob-ads --key campaign-report.csv /tmp/x   # excessive action: the leaver reads ads data (expected: AccessDenied)
as ads-analyst s3api get-object --bucket oob-ads --key campaign-report.csv /tmp/x   # needed action: the current analyst still reads it (expected: allowed)
