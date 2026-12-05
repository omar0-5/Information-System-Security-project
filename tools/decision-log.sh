# Tool: LocalStack decision log (paper section 5.2.6) - evidence for any row; run it after a step, e.g. after 4-check.sh
echo "== LocalStack decision log =="   # print the header

docker logs localstack-aws 2>&1 | grep -E "explicitly denied|implicitly denied|=> 403" | tail -20   # print the LocalStack container's log (2>&1 sends its error output into the same pipe), keep only deny decisions and 403 responses (grep -E = match any of the patterns), and show the last 20 lines
