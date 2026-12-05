# Row 4 (Owner over-shares finance, DAC) · Step 2: Detect
echo "== Row 4 · Detect =="   # print the step header

adm s3api get-bucket-policy --bucket oob-finance --query Policy --output text | grep -o '"Resource":"[^"]*"'   # read the bucket policy (--query Policy --output text = just the policy text) and let grep -o print only the "Resource":"..." part: oob-finance/* = the whole bucket
