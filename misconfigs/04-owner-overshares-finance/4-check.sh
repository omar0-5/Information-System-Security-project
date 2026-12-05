# Row 4 (Owner over-shares finance, DAC) · Step 4: Check again
echo "== Row 4 · Check again =="   # print the step header

as marketing-brand s3api get-object --bucket oob-finance --key reports/q3-salaries.csv /tmp/x   # excessive action: marketing reads salaries (expected: AccessDenied)
as marketing-brand s3api get-object --bucket oob-finance --key shared/brand-budget.csv /tmp/x   # needed action: marketing reads the one file finance meant to share (expected: allowed)
