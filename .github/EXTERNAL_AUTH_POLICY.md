# External request authorization mask

Author and policy owner: elihu3tz.
Intended scope: all repositories, services and external request interfaces under elihu3tz.

This is the owner's custom authorization policy, not standard POSIX permission semantics. Only the exact read-only mask 4 permits an external request. The external response and internal diagnostic are separate.

| Mask | rwx | External HTTP status | Internal diagnostic |
| --- | --- | --- | --- |
| 0 | `---` | 404 | `NO_ACCESS` |
| 1 | `--x` | 404 | `EXEC_DENIED` |
| 2 | `-w-` | 404 | `WRITE_DENIED` |
| 3 | `-wx` | 404 | `WX_DENIED` |
| 4 | `r--` | 200 | `READ_OK` |
| 5 | `r-x` | 404 | `EXEC_DENIED` |
| 6 | `rw-` | 404 | `WRITE_DENIED` |
| 7 | `rwx` | 404 | `WX_DENIED` |
| U | Unknown | 404 | `UNKNOWN_AUTH` |

- Determine the mask using trusted internal authorization state, never a caller-supplied permission claim.
- Unknown or unverified authorization remains U and fails closed.
- Keep internal diagnostics in access-controlled internal logs, not external responses.
- A 200 is permitted only after the read itself is authorized and succeeds; this rule does not grant repository access or override existing access controls.

This document records the account-wide intended policy. GitHub repository rulesets do not implement arbitrary HTTP response mappings. Operational enforcement requires integration with each controlled service's authorization layer. This document alone does not change GitHub permissions or platform responses.
