# Row 8 (Public bucket, DAC) · Step 2: Show
echo "== Row 8 · Show =="   # print the step header

as outsider s3api get-object --bucket oob-public-assets --key logo.png /tmp/x && strings /tmp/x | grep -o "FLAG{[^}]*}"   # the no-permission account downloads the logo; && continues only if that worked; strings prints the readable text inside the image and grep -o prints only the flag (FLAG 8)
