# Row 8 (Public bucket, DAC) · Step 3: Fix
echo "== Row 8 · Fix =="   # print the step header

adm s3api delete-bucket-policy --bucket oob-public-assets   # delete the public (Principal "*") bucket policy: on LocalStack this is what blocks the outsider
# Turn on all four Block Public Access settings (on real AWS they also stop a new public policy; LocalStack stores but does not enforce them).
adm s3api put-public-access-block --bucket oob-public-assets --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

# No "sleep 10" in this row: the commands file has no wait here (like row 4, the fix changes a bucket policy, not an IAM policy).
