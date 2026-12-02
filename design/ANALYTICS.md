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
| `notification_sent`               | Send succeeds, throttles, or the daily cap skips it (Capped) | category, result, logged on (defender or raider) |
| `notification_join`               | Join with launch data              | category                                     |
| `optin_prompted` / `optin_result` | Prompt shown / answered            | trigger, accepted                            |
| `purchase`                        | Receipt granted                    | product, price                               |
| `purchase_refused`                | Receipt the server will not grant  | product (or unknown), reason                 |
| `rebirth`                         | Rebirth                            | count, days since join                       |
| `session_end`                     | Leave                              | session length, raids, steals                |
| `event_started_seen`              | A player sees an active night event, once per session (F23) | hours since the event started |
| `event_wisp_collected`            | A wisp pickup grants shards (F23)  | shards, capped by the daily cap?             |
| `event_item_bought`               | An event shop purchase (F23)       | kind (egg or critter), price, mutation       |

Funnels: onboarding (join → first hatch → first collect → first steal → first raid), in the
order of the guided first session (GDD "First session", F02). First steal is the guided steal
on the tutorial den, or any earlier steal carried home or escaped with. First raid is the first
async raid started within 7 days of the first join. A player who opens the raid portal before
the guided steal logs first raid first. Roblox then counts first steal as reached (skipped
onboarding steps count as completed), so step 4 can over-count. Compare it with the
`onboarding_step` stealHome count. Raid flow (portal → target picked → raid started → escaped).

