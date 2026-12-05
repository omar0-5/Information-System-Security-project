# Row 2 · Group self-join

| | |
|---|---|
| **Model** | RBAC |
| **Account** | `intern-data` (intern, Data Engineering) |
| **What's wrong** | `iam:AddUserToGroup` on `"*"`: the intern may add any user, including itself, to any group, including `oob-admins`. |
| **Fix** | Remove `iam:AddUserToGroup` from the intern's policy; remove the intern from `oob-admins`. |
| **Flag** | `FLAG{this_is_the_misconfig_number_2}` (in `oob-it-secrets/flag2.txt`) |

## Run order
```bash
source ./frypty-setup.sh
source misconfigs/02-group-self-join/1-detect.sh
source misconfigs/02-group-self-join/2-show.sh     # contains a sleep 10 after the self-join
source misconfigs/02-group-self-join/3-fix.sh      # ends with sleep 10
source misconfigs/02-group-self-join/4-check.sh
```

## Intended output
| Step | Command | Intended output |
|---|---|---|
| 1 Detect | `simulate-principal-policy` (AddUserToGroup on oob-admins) | `"allowed"` |
| 2 Show | `as intern-data iam create-user` (control) | `AccessDenied` |
| 2 Show | self-join + read `flag2.txt` | the join prints nothing (success), then `FLAG{this_is_the_misconfig_number_2}` |
| 2 Show | `get-group --group-name oob-admins` | `intern-data` is in the group |
| 4 Check | `as intern-data iam add-user-to-group` | `AccessDenied` |
| 4 Check | `as intern-data s3api list-buckets` | the bucket list (allowed) |

## Expected before / after (Table 4)
| Action and resource | Needed | Before | After |
|---|---|---|---|
| `iam:AddUserToGroup`, oob-admins (itself) | No | Allowed | Denied |
| `iam:CreateUser` after joining oob-admins | No | Allowed | Denied |
| `s3:ListAllMyBuckets`, all buckets | Yes | Allowed | Allowed |

## LocalStack notes (Table 7)
- LocalStack reuses recent allow/deny decisions for a few seconds. That is why the show step waits 10 s after the self-join, and the fix step waits 10 s before the check.
