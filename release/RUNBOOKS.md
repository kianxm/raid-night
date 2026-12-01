# Runbooks

Moved from the retired docs/playbook.md (Appendices E and F). Publishing and every live action here is the owner's (Gate D).

## Launch-day runbook

**T-24 h:** build frozen on `main`; kill switches tested; rollback place version noted;
creators briefed; ads scheduled (not live).
**T-0:** publish; post clips; creators go live; ads on at low budget.
**T+0 to T+6 h:** integration watches every 15 minutes: errors, duplication alarm, DataStore
and MemoryStore throttling, server memory, purchase failures, like ratio.
**Rollback triggers:** any duplication alarm, data loss report, or purchase failures above a
trickle → flip the relevant kill switch first (`asyncRaids`, `trading`, `purchases`), then
roll back the place version if needed.
**T+72 h:** gate report to Kian: retention, sessions per user, revenue per daily user,
top player complaints.

## Incident runbook

| Severity | Example                                          | First action                                                                    |
| -------- | ------------------------------------------------ | ------------------------------------------------------------------------------- |
| Sev-1    | Duplication, data loss, purchases not granted    | Kill switch now; stop all other work; fix; reviewer sign-off before re-enabling |
| Sev-2    | Raids failing, notifications broken, big exploit | Kill switch for that feature; fix within 24 h                                   |
| Sev-3    | Visual bugs, balance complaints                  | Next weekly update                                                              |

Every Sev-1 and Sev-2 gets a short write-up in `docs/incidents/` with cause and the test that
now prevents it.
