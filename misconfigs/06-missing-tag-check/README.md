# Row 6 · Missing tag check

| | |
|---|---|
| **Model** | ABAC (user tag `department` vs. object tag `department`) |
| **Account** | `all-staff` group (tagged users `finance-analyst` and `media-editor`) |
| **What's wrong** | The group policy uses `StringEqualsIfExists`. The condition is true when the object has **no** department tag, so an untagged object is open to every department. |
| **Fix** | `StringEquals` (tags must match) + a `Null` Deny for objects without a department tag; tag every object. |
| **Flag** | `FLAG{this_is_the_misconfig_number_6}` (in `oob-shared/media/unreleased-campaign.pdf`, uploaded without a tag) |

## Run order
```bash
source ./frypty-setup.sh
source misconfigs/06-missing-tag-check/1-detect.sh
source misconfigs/06-missing-tag-check/2-show.sh
source misconfigs/06-missing-tag-check/3-fix.sh      # ends with sleep 10
source misconfigs/06-missing-tag-check/4-check.sh
```

## Intended output
| Step | Command | Intended output |
|---|---|---|
| 1 Detect | `get-group-policy … \| grep IfExists` | a line containing `StringEqualsIfExists` |
| 1 Detect | tag loop over `oob-shared` | `media/unreleased-campaign.pdf -> NO TAG` (the other two objects show their tag) |
| 2 Show | `as finance-analyst` read `unreleased-campaign.pdf` | `FLAG{this_is_the_misconfig_number_6}` |
| 4 Check | `as finance-analyst` read `unreleased-campaign.pdf` | `AccessDenied` |
| 4 Check | `as media-editor` read `unreleased-campaign.pdf` | allowed |
| 4 Check | `as finance-analyst` read `finance/payroll.csv` | allowed |
| 4 Check | `as finance-analyst` read `media/post-123.jpg` | `AccessDenied` |

## Expected before / after (Table 4)
| Action and resource | Needed | Before | After |
|---|---|---|---|
| finance-analyst `s3:GetObject`, media/unreleased-campaign.pdf | No | Allowed | Denied |
| media-editor `s3:GetObject`, media/unreleased-campaign.pdf | Yes | Allowed | Allowed |
| finance-analyst `s3:GetObject`, finance/payroll.csv | Yes | Allowed | Allowed |
| finance-analyst `s3:GetObject`, media/post-123.jpg | No (control) | Denied (actual: **Allowed\***) | Denied |

## LocalStack notes (Table 7)
- \* LocalStack's `StringEqualsIfExists` also allows objects tagged for **another** department. On real AWS, finance-analyst reading `media/post-123.jpg` (tag `department=media`) is denied before the fix too; LocalStack allows it. This is a LocalStack error, not an error of the model. So the post-123.jpg test is only in `4-check.sh`, where LocalStack denies it as expected.
- LocalStack reuses recent allow/deny decisions for a few seconds, so the fix waits 10 s before the check.
