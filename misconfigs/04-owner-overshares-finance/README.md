# Row 4 · Owner over-shares finance

| | |
|---|---|
| **Model** | DAC (the owner decides who gets access) |
| **Account** | `finance-accountant` (owner of `oob-finance`) → `marketing-brand` |
| **What's wrong** | The owner wanted to share one folder with marketing, but the bucket policy shares the whole bucket (`oob-finance/*`). |
| **Fix** | The owner replaces the bucket policy with one limited to the `shared/` prefix (`oob-finance/shared/*`). |
| **Flag** | `FLAG{this_is_the_misconfig_number_4}` (in `oob-finance/reports/q3-salaries.csv`) |

## Run order
In this row the **show step comes first**, because the bucket policy doesn't exist until the owner shares the bucket.
```bash
source ./frypty-setup.sh
source misconfigs/04-owner-overshares-finance/1-show.sh
source misconfigs/04-owner-overshares-finance/2-detect.sh
source misconfigs/04-owner-overshares-finance/3-fix.sh     # no wait needed
source misconfigs/04-owner-overshares-finance/4-check.sh
```

## Intended output
| Step | Command | Intended output |
|---|---|---|
| 1 Show | `as marketing-brand` read `shared/brand-budget.csv` (control) | `AccessDenied` |
| 1 Show | owner sets `share-broad.json`, marketing reads salaries | the policy is set, then `FLAG{this_is_the_misconfig_number_4}` |
| 2 Detect | `get-bucket-policy … \| grep -o '"Resource":…'` | `"Resource":"arn:aws:s3:::oob-finance/*"` (the whole bucket) |
| 4 Check | `as marketing-brand` read `reports/q3-salaries.csv` | `AccessDenied` |
| 4 Check | `as marketing-brand` read `shared/brand-budget.csv` | allowed |

## Expected before / after (Table 4)
| Action and resource | Needed | Before | After |
|---|---|---|---|
| `s3:PutBucketPolicy`, oob-finance (finance-accountant) | Yes | Allowed | Allowed |
| `s3:GetObject`, oob-finance/reports/q3-salaries.csv | No | Allowed | Denied |
| `s3:GetObject`, oob-finance/shared/brand-budget.csv | Yes | Allowed | Allowed |

The owner's `s3:PutBucketPolicy` is tested in the show step (before) and in the fix step (after).

## LocalStack notes
- A bucket-policy change takes effect at once, so `3-fix.sh` has no `sleep 10`.
- Table 7: Block Public Access is stored but not enforced, so this row is fixed by changing the bucket policy itself.
