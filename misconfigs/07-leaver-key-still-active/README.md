# Row 7 · Leaver's account still active

| | |
|---|---|
| **Model** | Lifecycle (account / credential lifecycle) |
| **Account** | `ex-ads-analyst` (left the company; listed in HR's `/tmp/frypty-data/leavers.txt`) |
| **What's wrong** | The former employee's account and access key still work. |
| **Fix** | Explicit Deny-all policy on the user and its key set to `Inactive`; delete the user after the retention period. |
| **Flag** | `FLAG{this_is_the_misconfig_number_7}` (in `oob-ads/campaign-report.csv`) |

## Run order
```bash
source ./frypty-setup.sh
source misconfigs/07-leaver-key-still-active/1-detect.sh
source misconfigs/07-leaver-key-still-active/2-show.sh
source misconfigs/07-leaver-key-still-active/3-fix.sh     # ends with sleep 10
source misconfigs/07-leaver-key-still-active/4-check.sh
```

## Intended output
| Step | Command | Intended output |
|---|---|---|
| 1 Detect | credential report matched against `leavers.txt` | a row for `ex-ads-analyst` with `access_key_1_active = true` |
| 2 Show | `as ex-ads-analyst` read `campaign-report.csv` | `FLAG{this_is_the_misconfig_number_7}` |
| 4 Check | `as ex-ads-analyst` read `campaign-report.csv` | `AccessDenied` |
| 4 Check | `as ads-analyst` read `campaign-report.csv` | allowed |

## Expected before / after (Table 4)
| Action and resource | Needed | Before | After |
|---|---|---|---|
| ex-ads-analyst `s3:GetObject`, oob-ads/campaign-report.csv | No | Allowed | Denied |
| ads-analyst `s3:GetObject`, oob-ads/campaign-report.csv | Yes | Allowed | Allowed |

## LocalStack notes (Table 7)
- LocalStack does not check access-key status (Inactive or deleted), and the key's last-used date stays empty. So the explicit Deny-all is what blocks the leaver. Setting the key to Inactive is still part of the fix (it blocks the leaver on real AWS). The finding is detected with the credential report.
- LocalStack reuses recent allow/deny decisions for a few seconds, so the fix waits 10 s before the check.
