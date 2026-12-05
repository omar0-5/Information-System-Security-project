# Row 8 (Public bucket, DAC) · Step 1: Detect
echo "== Row 8 · Detect =="   # print the step header

# Print the public status of every bucket; only oob-public-assets should say IsPublic=True.
for b in $(adm s3api list-buckets --query 'Buckets[].Name' --output text); do   # loop over every bucket name (--query keeps only the names, --output text puts them on one line)
  echo "$b IsPublic=$(adm s3api get-bucket-policy-status --bucket $b --query PolicyStatus.IsPublic --output text 2>/dev/null || echo 'no policy')"   # print the bucket's IsPublic value; 2>/dev/null hides the error a bucket with no policy gives, and || then prints "no policy" instead
done   # end of the loop
