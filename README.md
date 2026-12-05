# Cloud Account Permission Review: Detecting Over-Privileged Identities in Cloud Environments

We built a fictional photo-and-video social media company, **Frypty**, inside a local AWS emulator (LocalStack) and planted **eight IAM misconfigurations** in it. Each one is handled in the same four steps: **detect** it, **show** that it leaks data (a flag), **fix** it, and **check again** that the excess access is gone while the access the job needs still works. We use only the AWS CLI and standard Kali Linux tools (`grep`, `jq`, `strings`).

**Team:** Layan Fakhoury, Masa Hijazi, Zina Hijazeen, Omar Nawahdah
**Course:** Information Systems Security
**University:** Princess Sumaya University for Technology (PSUT), Department of Computer Science, Amman, Jordan

> [!IMPORTANT]
> **Safety.** Everything runs only on a local LocalStack emulator on your own machine. No real AWS account is used: every command goes through the `adm` or `as` helper, and both always add `--endpoint-url http://localhost:4566`. All company data, people, numbers and flags are made up.
>
> `test` / `test` are LocalStack's **root** credentials. The `adm` helper uses them **only** to build the company, run detections and apply fixes. Root credentials skip the IAM policy checks, so they are **never** used for the before/after tests. Every test runs as a real IAM user through `as <user>`.

---

## Architecture

```mermaid
flowchart LR
  subgraph VM["Kali Linux VM"]
    CLI["AWS CLI v2<br/>(adm / as helpers)<br/>+ grep, jq, strings"]
    subgraph Docker["Docker"]
      LS["LocalStack<br/>ENFORCE_IAM=1<br/>DEBUG=1"]
    end
  end
  CLI -- "--endpoint-url http://localhost:4566" --> LS
```

Kali Linux runs in a virtual machine, Docker runs the LocalStack container, and the AWS CLI sends every request to LocalStack at `http://localhost:4566`. `ENFORCE_IAM=1` makes LocalStack check IAM policies on every request, and `DEBUG=1` logs each allow/deny decision.

## Prerequisites (Table 3)

| Item | Value |
|---|---|
| Host OS | Kali Linux (virtual machine) |
| Container runtime | Docker (`docker.io` package) |
| LocalStack CLI | `lstk` 1.5.0: `sudo npm install -g @localstack/lstk` |
| Cloud emulator | LocalStack 2026.10.8, Student plan (needs a LocalStack auth token) |
| Emulator settings | `~/.config/lstk/config.toml` containing `ENFORCE_IAM=1` and `DEBUG=1` |
| Client | AWS CLI v2 2.38.1, `--endpoint-url http://localhost:4566`, `AWS_MAX_ATTEMPTS=1` |
| Tools | `jq`, `grep`, `strings`, `curl` (health check), `python3` (to zip the Lambda code) |
| Optional | ImageMagick (`sudo apt install imagemagick`); the setup uses it to draw the images. Without it, the images are text placeholders. |

## Quick start

Load the setup with `source ./frypty-setup.sh`, then run each step with `source <step>.sh` (or paste its commands) in the same terminal. Run the setup again before each misconfiguration.

```bash
source ./frypty-setup.sh                           # restart LocalStack, rebuild the whole company
source misconfigs/08-public-bucket/1-detect.sh     # detect
source misconfigs/08-public-bucket/2-show.sh       # show (prints the flag)
source misconfigs/08-public-bucket/3-fix.sh        # fix
source misconfigs/08-public-bucket/4-check.sh      # check again
source tools/decision-log.sh                       # optional: LocalStack's deny decisions as evidence

source ./frypty-setup.sh                           # fresh company before the next row ...
```

Use `source`, not `bash`. The setup script defines the helpers below, and they must stay in your terminal for the step scripts to use them:

| Name | What it is |
|---|---|
| `adm …` | AWS CLI as the LocalStack administrator (root `test`/`test`): build, detect, fix |
| `as <user> …` | AWS CLI with one IAM user's access key: every before/after test |
| `mkuser` | creates an IAM user and an access key, stored in `KEY[user]` / `SEC[user]` |
| `pol <name>` | writes the JSON that follows to `/tmp/<name>.json` |
| `mkfn <fn> <role>` | as dev-media, creates a Lambda function that runs as `<role>` |
| `EP`, `ACCT`, `PARN` | `http://localhost:4566`, account `000000000000`, ARN of `media-policy` |

## The Frypty company

**10 IAM users**, each named after a job in a department:

| User | Job | Used in row |
|---|---|---|
| `dev-media` | Developer, Media Platform | 1, 3 |
| `intern-data` | Intern, Data Engineering | 2 |
| `finance-accountant` | Accountant, Finance & Accounting; owns `oob-finance` | 4 |
| `marketing-brand` | Marketing, Brand & Creative (no identity policy) | 4 |
| `dev-backend` | Backend developer, member of `eng-developers` | 5 |
| `media-editor` | Media editor, tag `department=media` | 6 |
| `finance-analyst` | Finance analyst, tag `department=finance` | 6 |
| `ex-ads-analyst` | Ads analyst who **left the company** (on HR's leavers list) | 7 |
| `ads-analyst` | Current ads analyst | 7 |
| `outsider` | No permissions; stands for anyone on the internet | 8 |

**3 groups:** `oob-admins` (full admin access), `eng-developers` (the row 5 developer policy), `all-staff` (the row 6 ABAC policy).

**2 roles** (both trust the Lambda service): `oob-admin-role` (full admin access) and `lambda-deploy` (no permissions).

**1 customer-managed policy:** `media-policy` (versioned; row 3).

**8 S3 buckets:**

| Bucket | Contents |
|---|---|
| `oob-it-secrets` | admin-only notes (flags 1 and 2) |
| `oob-media-uploads` | media photos (`post-001.jpg`) |
| `oob-finance` | `reports/` (salaries, bonuses: flags 3 and 4) and `shared/brand-budget.csv` |
| `oob-prod-photos` | production user photos `a.jpg`, `b.jpg` |
| `oob-dev-photos` | development copies `a.jpg`, `b.jpg` |
| `oob-shared` | department files with `department` tags, one of them untagged (flag 6) |
| `oob-ads` | ads campaign report (flag 7) |
| `oob-public-assets` | public logo (flag 8) |

All fake files are also written to `/tmp/frypty-data`. Each sensitive file holds `FLAG{this_is_the_misconfig_number_X}`: if an account can read a flag, it can read data it must not read.

## The review cycle

Every row follows the same four steps (Figure 3 in the paper):

1. **Detect:** read the policies, attributes or credential report with the AWS CLI (policy simulator, `get-bucket-policy-status`, credential report, `grep`) and find the misconfiguration.
2. **Show:** prove it as the affected user (`as <user>`): a short control test, then the excess access that prints the flag.
3. **Fix:** correct the policy with `adm` (or as the owner, in row 4), then **wait 10 s**. LocalStack reuses a recent allow/deny decision for a few seconds, so testing right away could show the old result. Rows 4 and 8 change a bucket policy and need no wait.
4. **Check again:** repeat the excess action (now denied) **and** the actions the job needs (still allowed), so the fix is not too strict.

## The 8 misconfigurations (Table 2)

| # | Misconfiguration | Model | Account | What's wrong | Fix |
|---|---|---|---|---|---|
| 1 | [Role passing to Lambda](misconfigs/01-passrole-to-lambda/) | RBAC | dev-media | May pass any role, including an admin role, to a Lambda function | `iam:PassRole` limited to the lambda-deploy role |
| 2 | [Group self-join](misconfigs/02-group-self-join/) | RBAC | intern-data | May add any user, including itself, to any group, including oob-admins | Remove `iam:AddUserToGroup`; remove the intern from oob-admins |
| 3 | [Policy-version rewrite](misconfigs/03-policy-version-rewrite/) | RBAC | dev-media | May publish a new default version of its own policy | Restore v1, delete v2, remove the version permissions |
| 4 | [Owner over-shares finance](misconfigs/04-owner-overshares-finance/) | DAC | finance-accountant → marketing-brand | Bucket policy shares the whole oob-finance bucket | Bucket policy limited to the `shared/` prefix |
| 5 | [Over-broad group policy](misconfigs/05-overbroad-group-policy/) | RBAC | eng-developers (dev-backend) | Developer policy allows deleting in oob-prod-* | Write only on oob-dev-*; explicit Deny on prod deletes |
| 6 | [Missing tag check](misconfigs/06-missing-tag-check/) | ABAC | all-staff (tagged users) | `StringEqualsIfExists` opens untagged objects to every department | `StringEquals` + `Null` deny; tag every object |
| 7 | [Leaver's account still active](misconfigs/07-leaver-key-still-active/) | Lifecycle | ex-ads-analyst | Former employee's key still works | Explicit Deny-all, key set Inactive; delete user after retention |
| 8 | [Public bucket](misconfigs/08-public-bucket/) | DAC | outsider | Bucket policy with Principal `"*"` | Delete the public bucket policy; set Block Public Access |

MAC is not included: AWS IAM has no system-enforced security labels or clearance levels.

## Results (Tables 4 and 5)

The permission map (Table 4) has **24 tested actions**: 12 excessive, 10 needed, and 2 controls.

| Row | Misconfiguration | Excessive allowed, expected before → after | Excessive allowed, actual before → after |
|---|---|---|---|
| 1 | Role passing to Lambda | 2 → 0 | 2 → 0 |
| 2 | Group self-join | 2 → 0 | 2 → 0 |
| 3 | Policy-version rewrite | 2 → 0 | 2 → 0 |
| 4 | Owner over-shares finance | 1 → 0 | 1 → 0 |
| 5 | Over-broad group policy | 2 → 0 | 2 → 0 |
| 6 | Missing tag check | 1 → 0 | 2\* → 0 |
| 7 | Leaver's account still active | 1 → 0 | 1 → 0 |
| 8 | Public bucket | 1 → 0 | 1 → 0 |
| | **Total** | **12 → 0** | **13\* → 0** |

- **13 excessive actions were allowed before the fixes, and 0 after.**
- **10 / 10 needed actions were still allowed after the fixes.** No fix was too strict.
- Every detection command flagged its misconfiguration, with **0 false positives** (for example, the 7 private buckets were not flagged in row 8).
- \* **The post-123.jpg LocalStack error.** 23 of the 24 tests match the expected result. In row 6, `finance-analyst` could read `media/post-123.jpg` before the fix, although that file is tagged `department=media`. On real AWS, `StringEqualsIfExists` compares the two tags and denies the request. LocalStack allowed it, so this is a LocalStack error, not an error of the model. After the fix, LocalStack denied it as expected.

## LocalStack limitations (Table 7)

| Limitation | Effect on the demonstration |
|---|---|
| Does not send the `iam:PassedToService` condition key | Row 1 fix shown without the condition |
| `StringEqualsIfExists` also allows objects tagged with another department | Row 6 "before" result for post-123.jpg is Allowed (real AWS: Denied) |
| Access key status (Inactive / deleted) not checked; last-used date empty | Row 7 blocks with explicit Deny; detected with the credential report |
| Block Public Access stored but not enforced | Rows 4 and 8 fixed by changing or deleting the bucket policy |
| Unsigned requests skip IAM checks | Row 8 outsider is a signed account with no permissions |
| Recent allow/deny decisions reused for a few seconds | Every test waits 10 s after a fix |
| AWS CLI retries slow requests | `AWS_MAX_ATTEMPTS=1` and `--cli-read-timeout 0` for Lambda commands |

## Repo layout

```
.
├── README.md                 this file
├── frypty-setup.sh           builds the whole company (source it before each row)
├── .gitignore
├── tools/
│   └── decision-log.sh       LocalStack deny decisions (evidence for any row)
└── misconfigs/
    ├── README.md             overview table of the 8 rows
    ├── 01-passrole-to-lambda/
    ├── 02-group-self-join/
    ├── 03-policy-version-rewrite/
    ├── 04-owner-overshares-finance/    (1-show, 2-detect, 3-fix, 4-check)
    ├── 05-overbroad-group-policy/
    ├── 06-missing-tag-check/
    ├── 07-leaver-key-still-active/
    └── 08-public-bucket/
        └── README.md, 1-detect.sh, 2-show.sh, 3-fix.sh, 4-check.sh
```

## References

- AWS: [Policy evaluation logic](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_evaluation-logic.html)
- AWS: [Grant a user permissions to pass a role to an AWS service](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_use_passrole.html)
- AWS: [Versioning IAM policies](https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_managed-versioning.html)
- AWS: [IAM JSON policy elements: Condition operators](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_elements_condition_operators.html)
- AWS: [Define permissions based on attributes with ABAC](https://docs.aws.amazon.com/IAM/latest/UserGuide/introduction_attribute-based-access-control.html)
- AWS: [Bucket policies for Amazon S3](https://docs.aws.amazon.com/AmazonS3/latest/userguide/bucket-policies.html)
- AWS: [Blocking public access to your Amazon S3 storage](https://docs.aws.amazon.com/AmazonS3/latest/userguide/access-control-block-public-access.html)
- AWS: [IAM policy testing with the IAM policy simulator](https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_testing-policies.html)
- AWS: [Generate credential reports for your AWS account](https://docs.aws.amazon.com/IAM/latest/UserGuide/credential-reports.html)
- AWS: [AWS CLI retries](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-retries.html)
- LocalStack: [Documentation](https://docs.localstack.cloud/), [IAM policy enforcement](https://docs.localstack.cloud/aws/capabilities/security-testing/iam-policy-enforcement/), [Explainable IAM](https://docs.localstack.cloud/aws/capabilities/security-testing/explainable-iam/)
- Rhino Security Labs: [AWS IAM privilege escalation: methods and mitigation](https://rhinosecuritylabs.com/aws/aws-privilege-escalation-methods-mitigation/)
- [Kali Linux documentation](https://www.kali.org/docs/), [Docker documentation](https://docs.docker.com/)
