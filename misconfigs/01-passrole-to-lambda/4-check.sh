# Row 1 (Role passing to Lambda, RBAC) · Step 4: Check again
echo "== Row 1 · Check again ==" # print the step header

mkfn fn-escalate2 oob-admin-role   # excessive action: try again to give a function the admin role (expected: AccessDeniedException on iam:PassRole)
mkfn fn-normal lambda-deploy       # needed action: normal deployment with the low-privilege role still works (expected: fn-normal)
