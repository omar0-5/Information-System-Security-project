# Row 3 · Policy-version rewrite

| | |
|---|---|
| **Model** | RBAC |
| **Account** | `dev-media` (developer, Media Platform) |
| **What's wrong** | The inline policy `self-edit` allows `iam:CreatePolicyVersion` + `iam:SetDefaultPolicyVersion` on dev-media's own customer-managed policy `media-policy` (`$PARN`). dev-media can publish an allow-everything v2 and make it the default. A customer-managed policy keeps up to 5 versions; only the default is live. |
| **Fix** | Restore v1 as the default, delete v2, remove the `self-edit` policy. |
| **Flag** | `FLAG{this_is_the_misconfig_number_3}` (in `oob-finance/reports/q3-bonuses.csv`) |

## Run order
```bash
source ./frypty-setup.sh
source misconfigs/03-policy-version-rewrite/1-detect.sh
source misconfigs/03-policy-version-rewrite/2-show.sh    # contains a sleep 10 after the rewrite
source misconfigs/03-policy-version-rewrite/3-fix.sh     # ends with sleep 10
source misconfigs/03-policy-version-rewrite/4-check.sh
```

## Intended output
| Step | Command | Intended output |
|---|---|---|
| 1 Detect | `list-user-policies --user-name dev-media` | `self-edit` is listed |
| 1 Detect | `get-user-policy … self-edit` | allows `iam:CreatePolicyVersion` and `iam:SetDefaultPolicyVersion` on `media-policy` |
| 2 Show | `as dev-media` read `q3-bonuses.csv` (control) | `AccessDenied` |
| 2 Show | `create-policy-version … --set-as-default` + read | a new version `v2`, then `FLAG{this_is_the_misconfig_number_3}` |
| 4 Check | `as dev-media iam create-policy-version` | `AccessDenied` |
| 4 Check | `as dev-media` read `oob-media-uploads/post-001.jpg` | allowed |

## Expected before / after (Table 4)
| Action and resource | Needed | Before | After |
|---|---|---|---|
| `iam:CreatePolicyVersion` + `SetDefaultPolicyVersion`, media-policy | No | Allowed | Denied |
| `s3:GetObject`, oob-finance/reports/q3-bonuses.csv | No | Allowed | Denied |
| `s3:GetObject`, oob-media-uploads/post-001.jpg | Yes | Allowed | Allowed |

## LocalStack notes (Table 7)
- LocalStack reuses recent allow/deny decisions for a few seconds, so the show step waits 10 s after publishing v2, and the fix waits 10 s before the check.
