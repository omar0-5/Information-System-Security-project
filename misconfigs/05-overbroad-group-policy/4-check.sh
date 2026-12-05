# Row 5 (Over-broad group policy, RBAC) · Step 4: Check again
echo "== Row 5 · Check again =="   # print the step header

as dev-backend s3api delete-object --bucket oob-prod-photos --key b.jpg   # excessive action: delete a prod photo (expected: AccessDenied)
as dev-backend s3api delete-bucket --bucket oob-prod-photos   # excessive action: delete the whole prod bucket (expected: AccessDenied)
as dev-backend s3api get-object --bucket oob-prod-photos --key b.jpg /tmp/x   # needed action: prod is read-only, so reading still works (expected: allowed)
as dev-backend s3api delete-object --bucket oob-dev-photos --key a.jpg   # needed action: normal dev work, delete in the dev bucket (expected: allowed)
