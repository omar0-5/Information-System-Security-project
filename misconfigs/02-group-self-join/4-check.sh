# Row 2 (Group self-join, RBAC) · Step 4: Check again
echo "== Row 2 · Check again =="   # print the step header

as intern-data iam add-user-to-group --group-name oob-admins --user-name intern-data   # excessive action: try to join the admins group again (expected: AccessDenied)
as intern-data s3api list-buckets --query 'Buckets[].Name'   # needed action: list the buckets (--query keeps only the names) (expected: the bucket list)
