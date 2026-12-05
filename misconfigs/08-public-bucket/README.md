# Row 8 · Public bucket

| | |
|---|---|
| **Model** | DAC (resource-based bucket policy) |
| **Account** | `outsider` (a signed-in account with **no** permissions, standing in for anyone on the internet) |
| **What's wrong** | The bucket policy on `oob-public-assets` has `"Principal": "*"`, so anyone can read the bucket. |
| **Fix** | Delete the public bucket policy; turn on all four Block Public Access settings. |
| **Flag** | `FLAG{this_is_the_misconfig_number_8}` (stored inside `oob-public-assets/logo.png`, drawn on the image and kept in its comment) |

## Run order
```bash
source ./frypty-setup.sh
source misconfigs/08-public-bucket/1-detect.sh
source misconfigs/08-public-bucket/2-show.sh
source misconfigs/08-public-bucket/3-fix.sh      # no wait in this row
source misconfigs/08-public-bucket/4-check.sh
```

## Intended output
| Step | Command | Intended output |
|---|---|---|
| 1 Detect | `get-bucket-policy-status` loop over all buckets | every bucket is `no policy` except `oob-public-assets IsPublic=True` |
| 2 Show | `as outsider` read `logo.png` + `strings \| grep -o` | `FLAG{this_is_the_misconfig_number_8}` |
| 4 Check | `as outsider` read `logo.png` | `AccessDenied` |
| 4 Check | `get-public-access-block` | all four settings are `true` |

## Expected before / after (Table 4)
| Action and resource | Needed | Before | After |
|---|---|---|---|
| outsider `s3:GetObject`, oob-public-assets/logo.png | No | Allowed | Denied |

## LocalStack notes (Table 7)
- Block Public Access is stored but not enforced. On real AWS those settings would also stop a new public policy. On LocalStack, deleting the bucket policy is what blocks the outsider.
- Unsigned requests skip IAM checks on LocalStack, so the "outsider" is a signed account with no permissions instead of an anonymous request.
- If the image was built without ImageMagick, `logo.png` is a text placeholder; `strings | grep -o` still finds the flag.
