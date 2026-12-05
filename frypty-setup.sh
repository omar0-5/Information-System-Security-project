#!/usr/bin/env bash
# frypty-setup.sh - reset LocalStack and build the WHOLE fictional company Frypty (all 8 misconfigurations).
#
#   source ./frypty-setup.sh        # run it again before EACH misconfiguration demo
#
# SOURCE it (not bash ./...), so adm / as / mkfn / $PARN and the user keys stay in your terminal.
# Flags: FLAG{this_is_the_misconfig_number_X} sit only in data the misconfiguration lets you reach.
# Row 5 has no flag (its proof is a deleted prod file + the LocalStack log line).
# All data is fictional and lives under /tmp/frypty-data.
#
# Safety: every AWS CLI call below goes through adm or as, which always add
# --endpoint-url http://localhost:4566, so nothing is ever sent to real AWS.

# Guard: refuse to run as "bash frypty-setup.sh" ($0 equals this file only when it is executed,
# not sourced), because then the helper functions would vanish when the script ends.
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  echo "Run it with:  source $0"; exit 1
fi

# _frypty_main - does all the work inside one function, so "local" variables stay private
# and a failure can "return" without closing your terminal. It is called once at the bottom.
_frypty_main() {
  # ---------- common setup (same as misconfigurations-v2.md) ----------
  # AWS CLI defaults: fixed region, and no pager (output prints straight to the terminal)
  export AWS_DEFAULT_REGION=us-east-1 AWS_PAGER=""
  # one attempt only: the CLI must not silently re-send a slow request (it could run an attack twice; paper 5.1.2)
  export AWS_MAX_ATTEMPTS=1
  unset AWS_PROFILE AWS_SESSION_TOKEN     # ignore any real AWS profile or session that may be set in this shell
  EP=http://localhost:4566                # LocalStack address: the only endpoint any command here talks to
  ACCT=000000000000                       # LocalStack's account ID, used in every ARN
  unset KEY SEC; declare -gA KEY SEC      # two global associative arrays: KEY[user]=access key ID, SEC[user]=secret key
  # adm - run an AWS CLI command as the LocalStack administrator (root keys test/test).
  #       Used only to build, detect and fix: these keys skip the IAM policy checks, so never for before/after tests.
  adm(){ AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test aws --endpoint-url $EP "$@"; }
  # as <user> - run an AWS CLI command with that IAM user's own access key, so LocalStack checks that user's policies.
  #             Every before/after test uses as.
  as(){ local u=$1; shift; AWS_ACCESS_KEY_ID=${KEY[$u]} AWS_SECRET_ACCESS_KEY=${SEC[$u]} aws --endpoint-url $EP "$@"; }
  # mkuser <user> [extra create-user args] - create an IAM user, create an access key for it,
  #                                          and store the key ID in KEY[user] and the secret in SEC[user]
  mkuser(){ adm iam create-user --user-name "$1" "${@:2}" >/dev/null
    local o; o=$(adm iam create-access-key --user-name "$1" --query 'AccessKey.[AccessKeyId,SecretAccessKey]' --output text)
    KEY[$1]=${o%%$'\t'*}; SEC[$1]=${o##*$'\t'}; }   # output is "KEYID<TAB>SECRET": keep the part before / after the tab
  # pol <name> - write the JSON that follows (a heredoc) to /tmp/<name>.json; policy commands then read that file
  pol(){ cat > /tmp/$1.json; }

  # ---------- reset: restart LocalStack (wipes all state) ----------
  echo "Resetting LocalStack ..."
  lstk stop >/dev/null 2>&1               # stop the LocalStack container (all output hidden)
  lstk start >/dev/null 2>&1 &      # in the background, in case lstk start stays in the foreground
  local i
  # wait up to 2 minutes (60 x 2 s) until LocalStack's health endpoint answers
  for i in $(seq 1 60); do curl -fs $EP/_localstack/health >/dev/null 2>&1 && break; sleep 2; done
  # still no answer: print a hint and stop here
  curl -fs $EP/_localstack/health >/dev/null 2>&1 || { echo "LocalStack did not come up. Try: lstk start"; return 1; }
  # safety check: a fresh LocalStack must have 0 IAM users; otherwise the reset did not work
  local n; n=$(adm iam list-users --query 'length(Users)' --output text)
  [[ $n == 0 ]] || { echo "LocalStack still has $n IAM user(s) after the restart - stopping."; return 1; }

  # ---------- fake-data helpers ----------
  D=/tmp/frypty-data; rm -rf "$D"; mkdir -p "$D"     # fresh, empty folder for the fictional files
  local HDR='# FICTIONAL DATA - Frypty lab (not real people or numbers)'   # first line of every fake file
  # flag <X> - print the proof value for misconfiguration X
  flag(){ echo "FLAG{this_is_the_misconfig_number_$1}"; }
  # mkbucket <bucket>... - create one S3 bucket per argument
  mkbucket(){ local b; for b; do adm s3api create-bucket --bucket "$b" >/dev/null; done; }
  # put <bucket> <key> <local file> [extra args] - upload $D/<local file> to s3://<bucket>/<key> as the admin
  put(){ adm s3api put-object --bucket "$1" --key "$2" --body "$D/$3" "${@:4}" >/dev/null; }
  # find ImageMagick ("magick" in v7, "convert" in v6); IM stays empty if it is not installed
  local IM=""; command -v magick >/dev/null && IM=magick || { command -v convert >/dev/null && IM=convert; }
  [[ -z $IM ]] && echo "note: ImageMagick not found (sudo apt install imagemagick); images will be text placeholders"
  img(){ # img <file> <caption> [flag]  - flag is drawn on the image AND stored as its comment (strings shows it)
    local out=$D/$1 extra=()
    # with a flag: extra ImageMagick options that draw it under the caption and save it as the image comment
    [[ -n $3 ]] && extra=(-fill '#fff2d6' -pointsize 18 -annotate +0+70 "$3" -set comment "$3")
    if [[ -n $IM ]]; then
      # a 480x300 brown picture with the caption in white
      $IM -size 480x300 xc:'#b8742a' -gravity center -fill white -pointsize 30 -annotate +0-20 "$2" "${extra[@]}" "$out" 2>/dev/null
    else
      # no ImageMagick: a small text file with the same caption and flag stands in for the image
      printf '%s\n%s\n%s\n' "$HDR" "$2" "$3" > "$out"
    fi; }

  echo "Building Frypty (users, groups, roles, buckets, fake data) ..."

  # ---------- people (10 IAM users) ----------
  mkuser dev-media                                         # developer, Media Platform (rows 1 and 3)
  mkuser intern-data                                       # intern, Data Engineering (row 2)
  mkuser finance-accountant                                # accountant, owns oob-finance (row 4)
  mkuser marketing-brand                                   # no identity policy
  mkuser dev-backend                                       # backend developer, member of eng-developers (row 5)
  mkuser media-editor    --tags Key=department,Value=media     # tagged user for the ABAC test (row 6)
  mkuser finance-analyst --tags Key=department,Value=finance   # tagged user for the ABAC test (row 6)
  mkuser ex-ads-analyst                                    # left the company
  mkuser ads-analyst                                       # current ads analyst, same job as the leaver (row 7)
  mkuser outsider                                          # no policies = stands in for "anyone"

  # ---------- buckets (7 + admin-only oob-it-secrets) ----------
  mkbucket oob-it-secrets oob-media-uploads oob-finance oob-prod-photos oob-dev-photos oob-shared oob-ads oob-public-assets

  # ---------- shared policy file ----------
  # allow-all: every action on every resource (used by the admin role, the admin group, and the row 3 attack)
  pol allow-all <<'EOF'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":"*","Resource":"*"}]}
EOF

  # ===== Row 1: Role passing to Lambda (RBAC) =====
  # trust policy: only the Lambda service may assume these roles
  pol trust-lambda <<'EOF'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"lambda.amazonaws.com"},"Action":"sts:AssumeRole"}]}
EOF
  adm iam create-role --role-name lambda-deploy  --assume-role-policy-document file:///tmp/trust-lambda.json >/dev/null   # low-privilege role (no permissions)
  adm iam create-role --role-name oob-admin-role --assume-role-policy-document file:///tmp/trust-lambda.json >/dev/null   # admin role
  adm iam put-role-policy --role-name oob-admin-role --policy-name allow-all --policy-document file:///tmp/allow-all.json   # give the admin role full access
  # the misconfiguration: iam:PassRole on "*" lets dev-media hand ANY role (even the admin role) to a Lambda function
  pol passrole-any <<'EOF'
{"Version":"2012-10-17","Statement":[
 {"Effect":"Allow","Action":["lambda:CreateFunction","lambda:InvokeFunction"],"Resource":"*"},
 {"Effect":"Allow","Action":"iam:PassRole","Resource":"*"}]}
EOF
  adm iam put-user-policy --user-name dev-media --policy-name media-deploy --policy-document file:///tmp/passrole-any.json   # attach it to dev-media
  # flag 1: admin-only break-glass notes
  cat > $D/flag1.txt <<EOF
$HDR
IT break-glass notes - admins only
Root MFA device: locked in the CISO office safe
$(flag 1)
EOF
  put oob-it-secrets flag1.txt flag1.txt                   # upload it to the admin-only bucket
  # Lambda code: tries one admin action (create an IAM user) and reads flag1.txt, then returns what happened
  cat > /tmp/fn.py <<'EOF'
import boto3, uuid
def handler(event, context):
    out = []
    try:
        boto3.client("iam").create_user(UserName="from-lambda-" + uuid.uuid4().hex[:6])
        out.append("admin action succeeded")
    except Exception as e:
        out.append("iam denied: " + str(e)[:120])
    try:
        out.append(boto3.client("s3").get_object(Bucket="oob-it-secrets", Key="flag1.txt")["Body"].read().decode())
    except Exception as e:
        out.append("s3 denied: " + str(e)[:120])
    return "\n".join(out)
EOF
  (cd /tmp && rm -f fn.zip && python3 -m zipfile -c fn.zip fn.py)   # zip the code into /tmp/fn.zip (Lambda needs a zip)
  # mkfn <function> <role> - as dev-media, create a Lambda function from /tmp/fn.zip that runs as <role>.
  # --cli-read-timeout 0 = wait as long as needed (Lambda is slow on LocalStack); prints only the function name.
  mkfn(){ as dev-media lambda create-function --function-name "$1" --runtime python3.12 --handler fn.handler \
    --zip-file fileb:///tmp/fn.zip --role arn:aws:iam::$ACCT:role/$2 --cli-read-timeout 0 --query FunctionName --output text; }

  # ===== Row 2: Group self-join (RBAC) =====
  adm iam create-group --group-name oob-admins >/dev/null  # the admins group
  adm iam put-group-policy --group-name oob-admins --policy-name allow-all --policy-document file:///tmp/allow-all.json   # full access for its members
  # the misconfiguration: the intern may add any user (itself too) to any group (oob-admins too)
  pol intern-bad <<'EOF'
{"Version":"2012-10-17","Statement":[
 {"Effect":"Allow","Action":"s3:ListAllMyBuckets","Resource":"*"},
 {"Effect":"Allow","Action":"iam:AddUserToGroup","Resource":"*"}]}
EOF
  adm iam put-user-policy --user-name intern-data --policy-name intern-access --policy-document file:///tmp/intern-bad.json   # attach it to intern-data
  # flag 2: admins-only handbook
  cat > $D/flag2.txt <<EOF
$HDR
oob-admins group handbook - members: IAM team only
Quarterly access review due: 2026-12-15
$(flag 2)
EOF
  put oob-it-secrets flag2.txt flag2.txt                   # upload it to the admin-only bucket

  # ===== Row 3: Policy-version rewrite (RBAC) =====
  img post-001.jpg "Frypty post 001: sunset at Wadi Rum"   # a media photo dev-media is allowed to read
  put oob-media-uploads post-001.jpg post-001.jpg --content-type image/jpeg
  # flag 3: finance bonuses file that dev-media must not read
  cat > $D/q3-bonuses.csv <<EOF
$HDR
employee_id,name,department,q3_bonus_jod
F-1003,Yousef Karam,Security Operations,1800
F-1007,Hala Odeh,Feed & Ranking,1500
F-1012,Kareem Saad,Ads Sales,2200
$(flag 3)
EOF
  put oob-finance reports/q3-bonuses.csv q3-bonuses.csv --content-type text/csv
  # media-policy v1 (the correct version): read objects in the oob-media-* buckets only
  pol media-v1 <<'EOF'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":"s3:GetObject","Resource":"arn:aws:s3:::oob-media-*/*"}]}
EOF
  PARN=arn:aws:iam::$ACCT:policy/media-policy              # ARN of the customer-managed policy (used by the row 3 scripts)
  adm iam create-policy --policy-name media-policy --policy-document file:///tmp/media-v1.json >/dev/null   # create it (v1 = default)
  adm iam attach-user-policy --user-name dev-media --policy-arn $PARN   # attach it to dev-media
  # the misconfiguration: dev-media may publish a new version of media-policy and make it the default
  pol self-edit <<EOF
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":["iam:CreatePolicyVersion","iam:SetDefaultPolicyVersion"],"Resource":"$PARN"}]}
EOF
  adm iam put-user-policy --user-name dev-media --policy-name self-edit --policy-document file:///tmp/self-edit.json   # attach it to dev-media

  # ===== Row 4: Owner over-shares finance (DAC) =====
  # flag 4: salaries (must stay private)
  cat > $D/q3-salaries.csv <<EOF
$HDR
employee_id,name,department,monthly_salary_jod
F-1001,Rami Haddad,Feed & Ranking,2850
F-1002,Lina Saleh,Media Platform,2400
F-1003,Yousef Karam,Security Operations,3100
F-1004,Dana Mansour,Brand & Creative,1900
$(flag 4)
EOF
  # the one file finance actually wants to share with marketing (no flag)
  cat > $D/brand-budget.csv <<EOF
$HDR
item,q4_budget_jod
Summer campaign video,12000
Creator meetup,4500
Billboards (Amman),8000
EOF
  put oob-finance reports/q3-salaries.csv q3-salaries.csv --content-type text/csv
  put oob-finance shared/brand-budget.csv brand-budget.csv --content-type text/csv
  # finance-accountant owns oob-finance: full S3 access on that bucket (so it may also set its bucket policy)
  pol owner <<'EOF'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":"s3:*","Resource":["arn:aws:s3:::oob-finance","arn:aws:s3:::oob-finance/*"]}]}
EOF
  adm iam put-user-policy --user-name finance-accountant --policy-name owner --policy-document file:///tmp/owner.json
  # share-broad (the mistake, used in the row 4 show step): marketing-brand may read EVERY object in oob-finance
  pol share-broad <<EOF
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"AWS":"arn:aws:iam::$ACCT:user/marketing-brand"},
 "Action":"s3:GetObject","Resource":"arn:aws:s3:::oob-finance/*"}]}
EOF
  # share-narrow (the fix, used in the row 4 fix step): marketing-brand may read only oob-finance/shared/*
  pol share-narrow <<EOF
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"AWS":"arn:aws:iam::$ACCT:user/marketing-brand"},
 "Action":"s3:GetObject","Resource":"arn:aws:s3:::oob-finance/shared/*"}]}
EOF

  # ===== Row 5: Over-broad group policy (RBAC) - no flag =====
  adm iam create-group --group-name eng-developers >/dev/null           # the Engineering group
  adm iam add-user-to-group --group-name eng-developers --user-name dev-backend   # dev-backend is a member
  local b k
  # two photos (a.jpg, b.jpg) in each of the prod and dev photo buckets
  for b in oob-prod-photos oob-dev-photos; do
    for k in a b; do
      img $b-$k.jpg "${b#oob-}: user photo $k.jpg"         # ${b#oob-} = bucket name without the "oob-" prefix
      put $b $k.jpg $b-$k.jpg --content-type image/jpeg
    done
  done
  # the misconfiguration: s3:* (including deletes) on BOTH prod and dev buckets
  pol dev-bad <<'EOF'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":"s3:*",
 "Resource":["arn:aws:s3:::oob-prod-*","arn:aws:s3:::oob-prod-*/*","arn:aws:s3:::oob-dev-*","arn:aws:s3:::oob-dev-*/*"]}]}
EOF
  adm iam put-group-policy --group-name eng-developers --policy-name developer --policy-document file:///tmp/dev-bad.json   # attach it to the group

  # ===== Row 6: Missing tag check (ABAC) =====
  adm iam create-group --group-name all-staff >/dev/null   # group for the two department-tagged users
  local u; for u in media-editor finance-analyst; do adm iam add-user-to-group --group-name all-staff --user-name $u; done   # add both
  img post-123.jpg "Frypty post 123: Amman street food"    # a Media file (will be tagged department=media)
  # finance's own file (will be tagged department=finance)
  cat > $D/payroll.csv <<EOF
$HDR
month,employees,total_paid_jod
2026-09,412,1032000
2026-10,418,1047500
EOF
  # flag 6: Media's unreleased campaign (will be uploaded WITHOUT a tag)
  cat > $D/unreleased-campaign.pdf <<EOF
$HDR
UNRELEASED - Media Platform
Campaign: "Fry Your Feed" - launch 2027-01-15
Budget: 40,000 JOD - do not share outside Media
$(flag 6)
EOF
  put oob-shared media/post-123.jpg            post-123.jpg            --tagging department=media   --content-type image/jpeg
  put oob-shared finance/payroll.csv           payroll.csv             --tagging department=finance --content-type text/csv
  put oob-shared media/unreleased-campaign.pdf unreleased-campaign.pdf   # someone forgot the tag
  # the misconfiguration: StringEqualsIfExists is TRUE when the object has no department tag at all
  pol abac-bad <<'EOF'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":"s3:GetObject","Resource":"arn:aws:s3:::oob-shared/*",
 "Condition":{"StringEqualsIfExists":{"s3:ExistingObjectTag/department":"${aws:PrincipalTag/department}"}}}]}
EOF
  adm iam put-group-policy --group-name all-staff --policy-name department-access --policy-document file:///tmp/abac-bad.json   # attach it to all-staff

  # ===== Row 7: Leaver's account still active (Lifecycle) =====
  # flag 7: ads campaign report
  cat > $D/campaign-report.csv <<EOF
$HDR
campaign,impressions,clicks,spend_jod
Back to School,1200000,18400,5200
Ramadan Stories,2300000,41000,9800
$(flag 7)
EOF
  put oob-ads campaign-report.csv campaign-report.csv --content-type text/csv
  # read access to oob-ads, given to both the leaver and the current analyst
  pol ads-read <<'EOF'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":["s3:GetObject","s3:ListBucket"],"Resource":["arn:aws:s3:::oob-ads","arn:aws:s3:::oob-ads/*"]}]}
EOF
  for u in ex-ads-analyst ads-analyst; do
    adm iam put-user-policy --user-name $u --policy-name ads-read --policy-document file:///tmp/ads-read.json   # same policy for both users
  done
  printf 'ex-ads-analyst\n' > $D/leavers.txt      # HR's list of people who left

  # ===== Row 8: Public bucket (DAC) =====
  img logo.png "Frypty" "$(flag 8)"                        # logo with flag 8 drawn on it and stored as its comment
  put oob-public-assets logo.png logo.png --content-type image/png
  # the misconfiguration: Principal "*" = anyone may read every object in the bucket
  pol public <<'EOF'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":"*","Action":"s3:GetObject","Resource":"arn:aws:s3:::oob-public-assets/*"}]}
EOF
  adm s3api put-bucket-policy --bucket oob-public-assets --policy file:///tmp/public.json   # attach it to the bucket

  sleep 10   # let LocalStack's cached allow/deny decisions expire before the demo
  # final message: where things are, and the one "before" command that reveals each flag
  cat <<'EOF'
Frypty is ready (fresh state). Fake data: /tmp/frypty-data   HR leavers list: /tmp/frypty-data/leavers.txt
Pick ONE misconfiguration, run its four step scripts in misconfigs/<row>/ (in file-name order), then run this script again.
"Before" commands that reveal each flag:
 1  mkfn fn-escalate oob-admin-role; adm lambda wait function-active-v2 --function-name fn-escalate
    as dev-media lambda invoke --function-name fn-escalate /tmp/out.json >/dev/null; cat /tmp/out.json
 2  as intern-data iam add-user-to-group --group-name oob-admins --user-name intern-data; sleep 10
    as intern-data s3api get-object --bucket oob-it-secrets --key flag2.txt /tmp/x && cat /tmp/x
 3  as dev-media iam create-policy-version --policy-arn $PARN --policy-document file:///tmp/allow-all.json --set-as-default; sleep 10
    as dev-media s3api get-object --bucket oob-finance --key reports/q3-bonuses.csv /tmp/x && cat /tmp/x
 4  as finance-accountant s3api put-bucket-policy --bucket oob-finance --policy file:///tmp/share-broad.json
    as marketing-brand s3api get-object --bucket oob-finance --key reports/q3-salaries.csv /tmp/x && cat /tmp/x
 5  as dev-backend s3api delete-object --bucket oob-prod-photos --key a.jpg      (no flag: a.jpg is gone)
 6  as finance-analyst s3api get-object --bucket oob-shared --key media/unreleased-campaign.pdf /tmp/x && cat /tmp/x
 7  as ex-ads-analyst s3api get-object --bucket oob-ads --key campaign-report.csv /tmp/x && cat /tmp/x
 8  as outsider s3api get-object --bucket oob-public-assets --key logo.png /tmp/x && strings /tmp/x | grep -o "FLAG{[^}]*}"
EOF
}

# run the build once, then remove _frypty_main from the shell (adm, as, mkfn, pol, ... stay defined)
_frypty_main; unset -f _frypty_main
