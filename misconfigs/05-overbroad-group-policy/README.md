# Row 5 · Over-broad group policy

| | |
|---|---|
| **Model** | RBAC |
| **Account** | `eng-developers` group (member `dev-backend`) |
| **What's wrong** | The developer group policy allows `s3:*` on `oob-prod-*` as well as `oob-dev-*`, so a developer can delete production objects and buckets. |
| **Fix** | Full access only on `oob-dev-*`, read-only on `oob-prod-*`, and an explicit **Deny** on prod deletes/writes (an explicit Deny always beats an Allow). |
| **Flag** | none: the proof is a deleted production file (`oob-prod-photos/a.jpg`) |

## Run order
```bash
source ./frypty-setup.sh
source misconfigs/05-overbroad-group-policy/1-detect.sh
source misconfigs/05-overbroad-group-policy/2-show.sh
source misconfigs/05-overbroad-group-policy/3-fix.sh      # ends with sleep 10
source misconfigs/05-overbroad-group-policy/4-check.sh
```

## Intended output
| Step | Command | Intended output |
|---|---|---|
| 1 Detect | `simulate-principal-policy` (DeleteObject, DeleteBucket on prod) | both `s3:DeleteObject` and `s3:DeleteBucket` are `allowed` |
| 2 Show | `as dev-backend` delete `a.jpg`, then list prod | the delete succeeds; the listing shows only `b.jpg` |
| 4 Check | `as dev-backend` delete prod `b.jpg` | `AccessDenied` |
| 4 Check | `as dev-backend` delete bucket `oob-prod-photos` | `AccessDenied` |
| 4 Check | `as dev-backend` read prod `b.jpg` | allowed |
| 4 Check | `as dev-backend` delete dev `a.jpg` | allowed |

## Expected before / after (Table 4)
| Action and resource | Needed | Before | After |
|---|---|---|---|
| `s3:DeleteObject`, oob-prod-photos/* | No | Allowed | Denied |
| `s3:DeleteBucket`, oob-prod-photos | No | Allowed | Denied |
| `s3:GetObject`, oob-prod-photos/* | Yes | Allowed | Allowed |
| `s3:DeleteObject`, oob-dev-photos/* | Yes | Allowed | Allowed |

The detect step uses the policy simulator instead of a real delete, so detection changes nothing. "Before" for `s3:DeleteBucket` comes from the simulator; the show step only deletes an object.

## LocalStack notes (Table 7)
- LocalStack reuses recent allow/deny decisions for a few seconds, so the fix waits 10 s before the check.
