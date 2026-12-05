# Row 7 (Leaver's account still active, Lifecycle) · Step 2: Show
echo "== Row 7 · Show =="   # print the step header

as ex-ads-analyst s3api get-object --bucket oob-ads --key campaign-report.csv /tmp/x && cat /tmp/x   # the former employee downloads ads data with their old key to /tmp/x; && runs cat only if the download worked (prints FLAG 7)
