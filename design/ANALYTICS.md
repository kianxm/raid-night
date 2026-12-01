<!-- Moved from the retired docs/playbook.md (Appendix A). tests/specs/Analytics.spec.luau reads the table below. -->
# Appendix A: Analytics events

| Event                             | Fired when                         | Key fields                                   |
| --------------------------------- | ---------------------------------- | -------------------------------------------- |
| `onboarding_step`                 | Each onboarding step completes     | step, seconds since join                     |
| `egg_bought`                      | Egg purchased                      | tier, price, den level                       |
| `critter_placed`                  | Critter placed                     | tier, placement                              |
| `glow_collected`                  | Collect                            | amount, storage fill share                   |
| `raid_portal_opened`              | Portal opened                      | targets offered, revenge available           |
| `raid_started`                    | Raid starts                        | async or live, revenge, target power         |
| `raid_ended`                      | Raid ends                          | escaped, tier taken, glow, duration          |
| `raided_offline`                  | Debit lands on an offline defender | tier lost, glow lost                         |
| `raid_log_opened`                 | Log opened                         | entries since last visit                     |
| `revenge_started`                 | Revenge raid starts                | hours since being raided, from notification? |
| `notification_sent`               | Send succeeds or throttles         | category, result                             |
| `notification_join`               | Join with launch data              | category                                     |
| `optin_prompted` / `optin_result` | Prompt shown / answered            | trigger, accepted                            |
| `purchase`                        | Receipt granted                    | product, price                               |
| `rebirth`                         | Rebirth                            | count, days since join                       |
| `session_end`                     | Leave                              | session length, raids, steals                |

Funnels: onboarding (join → first hatch → first collect → first steal → first raid);
raid flow (portal → target picked → raid started → escaped).

