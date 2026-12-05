# The 8 misconfigurations

Each folder holds one misconfiguration and four step scripts, numbered in the order you run them:
`1-detect.sh`, `2-show.sh`, `3-fix.sh`, `4-check.sh`. Row 4 is the exception (`1-show.sh`, `2-detect.sh`, …), because its bucket policy doesn't exist until the owner shares the bucket.

Run `source ./frypty-setup.sh` from the repo root **before each row**, then `source` the four scripts in order in the same terminal.

| # | Misconfiguration | Model | Account | What's wrong | Fix | Folder |
|---|---|---|---|---|---|---|
| 1 | Role passing to Lambda | RBAC | dev-media | May pass any role, including an admin role, to a Lambda function | `iam:PassRole` limited to the lambda-deploy role | [01-passrole-to-lambda](01-passrole-to-lambda/) |
| 2 | Group self-join | RBAC | intern-data | May add any user, including itself, to any group, including oob-admins | Remove `iam:AddUserToGroup`; remove the intern from oob-admins | [02-group-self-join](02-group-self-join/) |
| 3 | Policy-version rewrite | RBAC | dev-media | May publish a new default version of its own policy | Restore v1, delete v2, remove the version permissions | [03-policy-version-rewrite](03-policy-version-rewrite/) |
| 4 | Owner over-shares finance | DAC | finance-accountant → marketing-brand | Bucket policy shares the whole oob-finance bucket | Bucket policy limited to the `shared/` prefix | [04-owner-overshares-finance](04-owner-overshares-finance/) |
| 5 | Over-broad group policy | RBAC | eng-developers (dev-backend) | Developer policy allows deleting in oob-prod-* | Write only on oob-dev-*; explicit Deny on prod deletes | [05-overbroad-group-policy](05-overbroad-group-policy/) |
| 6 | Missing tag check | ABAC | all-staff (tagged users) | `StringEqualsIfExists` opens untagged objects to every department | `StringEquals` + `Null` deny; tag every object | [06-missing-tag-check](06-missing-tag-check/) |
| 7 | Leaver's account still active | Lifecycle | ex-ads-analyst | Former employee's key still works | Explicit Deny-all, key set Inactive; delete user after retention | [07-leaver-key-still-active](07-leaver-key-still-active/) |
| 8 | Public bucket | DAC | outsider | Bucket policy with Principal `"*"` | Delete the public bucket policy; set Block Public Access | [08-public-bucket](08-public-bucket/) |

Rows 1, 2 and 3 are privilege-escalation paths: a non-admin user can end up with admin rights.
Each flag is `FLAG{this_is_the_misconfig_number_X}`; row 5 has no flag, and its proof is a deleted production file.

For extra evidence after any row, run [`tools/decision-log.sh`](../tools/decision-log.sh) to print LocalStack's deny decisions.
