# Row 1 · Role passing to Lambda

| | |
|---|---|
| **Model** | RBAC |
| **Account** | `dev-media` (developer, Media Platform) |
| **What's wrong** | `iam:PassRole` on `"*"`: dev-media may pass **any** role, including the admin role `oob-admin-role`, to a Lambda function. The function then does admin work for it. |
| **Fix** | `iam:PassRole` limited to the low-privilege role `lambda-deploy`; the admin function is deleted. |
| **Flag** | `FLAG{this_is_the_misconfig_number_1}` (in `oob-it-secrets/flag1.txt`) |

## Run order
```bash
source ./frypty-setup.sh                          # fresh company (from the repo root)
source misconfigs/01-passrole-to-lambda/1-detect.sh
source misconfigs/01-passrole-to-lambda/2-show.sh
source misconfigs/01-passrole-to-lambda/3-fix.sh   # ends with sleep 10
source misconfigs/01-passrole-to-lambda/4-check.sh
```

## Intended output
| Step | Command | Intended output |
|---|---|---|
| 1 Detect | `get-user-policy … media-deploy` | the policy allows `iam:PassRole` on `"*"` |
| 1 Detect | `simulate-principal-policy` (PassRole on oob-admin-role) | `"allowed"` |
| 2 Show | `as dev-media iam create-user` (control) | `AccessDenied` on `iam:CreateUser` |
| 2 Show | `mkfn fn-escalate oob-admin-role` + invoke | `admin action succeeded`, then `FLAG{this_is_the_misconfig_number_1}` |
| 2 Show | `list-users … \| grep from-lambda` | one `from-lambda-xxxxxx` user |
| 4 Check | `mkfn fn-escalate2 oob-admin-role` | `AccessDeniedException` on `iam:PassRole` |
| 4 Check | `mkfn fn-normal lambda-deploy` | `fn-normal` |

## Expected before / after (Table 4)
| Action and resource | Needed | Before | After |
|---|---|---|---|
| `iam:CreateUser` directly | No (control) | Denied | Denied |
| `lambda:CreateFunction` + `iam:PassRole`, oob-admin-role | No | Allowed | Denied |
| `iam:CreateUser` from Lambda as oob-admin-role | No | Allowed | Denied |
| `lambda:CreateFunction` + `iam:PassRole`, lambda-deploy | Yes | Allowed | Allowed |

## LocalStack notes (Table 7)
- LocalStack does not send the `iam:PassedToService` condition key, so the fix is shown without that condition.
- Lambda is slow on LocalStack and the AWS CLI retries slow requests. `AWS_MAX_ATTEMPTS=1` (set by the setup) and `--cli-read-timeout 0` (in `mkfn` and on `lambda invoke`) stop the attack running twice.
