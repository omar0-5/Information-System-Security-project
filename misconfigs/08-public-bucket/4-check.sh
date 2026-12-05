# Row 8 (Public bucket, DAC) · Step 4: Check again
echo "== Row 8 · Check again =="   # print the step header

as outsider s3api get-object --bucket oob-public-assets --key logo.png /tmp/x   # excessive action: the outsider reads the logo (expected: AccessDenied)
adm s3api get-public-access-block --bucket oob-public-assets   # confirm Block Public Access is configured (expected: all four settings true)
