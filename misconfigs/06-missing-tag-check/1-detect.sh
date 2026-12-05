# Row 6 (Missing tag check, ABAC) · Step 1: Detect
echo "== Row 6 · Detect =="   # print the step header

adm iam get-group-policy --group-name all-staff --policy-name department-access | grep IfExists   # print the all-staff group policy and keep only the line with the weak operator StringEqualsIfExists

# Print every object in oob-shared with its department tag, so the untagged one stands out.
for k in $(adm s3api list-objects-v2 --bucket oob-shared --query 'Contents[].Key' --output text); do   # loop over every object key (--query keeps only the keys, --output text puts them on one line)
  t=$(adm s3api get-object-tagging --bucket oob-shared --key "$k" --query 'TagSet[?Key==`department`].Value' --output text)   # read this object's department tag value into $t (empty if it has none)
  echo "$k -> ${t:-NO TAG}"   # print "key -> tag"; ${t:-NO TAG} prints "NO TAG" when $t is empty
done   # end of the loop
