# Row 7 (Leaver's account still active, Lifecycle) · Step 1: Detect
echo "== Row 7 · Detect =="   # print the step header

adm iam generate-credential-report >/dev/null; sleep 2   # ask IAM to build the credential report (>/dev/null hides the status reply), then give it 2 s to finish
adm iam get-credential-report --query Content --output text | base64 -d > /tmp/report.csv   # download the report (--query Content = only the report body), decode it from base64 and save it as CSV
{ head -1 /tmp/report.csv; grep -F -f /tmp/frypty-data/leavers.txt /tmp/report.csv; } | cut -d, -f1,9,10 | column -t -s,   # print the header row plus the rows of users on HR's leavers list, keep columns 1,9,10 (user, access_key_1_active, access_key_1_last_rotated) and line them up as a table
