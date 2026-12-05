# Row 5 (Over-broad group policy, RBAC) · Step 2: Show (no flag: the proof is a deleted production file)
echo "== Row 5 · Show =="   # print the step header

as dev-backend s3api delete-object --bucket oob-prod-photos --key a.jpg   # a developer deletes a live production photo (succeeds)
as dev-backend s3api list-objects-v2 --bucket oob-prod-photos --query 'Contents[].Key'   # list what is left in prod (--query keeps only the file names): only b.jpg, a.jpg is gone
