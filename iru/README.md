# Iru (formerly Kandji) Custom Scripts

The self-healing scripts from this toolkit, ported to **Iru Custom Scripts**. Each folder below is one Custom Script library item: an **audit** script that checks for drift, and a **remediation** script that fixes it. Add the items to your Blueprints and they run on the schedule you choose. No Smart Groups or policy triggers are needed.

> ⚠️ Ported from the Jamf versions and tested on Linux with the macOS commands simulated, but **not yet run on a real Mac under an Iru tenant**. Test each item on a non-production Blueprint first.

## How each item works

| Script | Exit 0 | Non-zero |
|---|---|---|
| `audit.*` | Compliant; nothing runs | Drift found; Iru runs the remediation script |
| `remediation.*` | Fixed (or nothing to do) | Couldn't fix; check the log |

Every audit prints one `PASS:` / `FAIL:` line, and every remediation logs timestamped lines, so the reason shows in the item's output.

**To deploy one:**
1. Add a Custom Script library item in Iru.
2. Paste `audit.*` as the audit script, turn on remediation and paste `remediation.*`.
3. Edit the **Configuration** block at the top of **both** scripts. Iru scripts take no parameters, so values live in variables.
4. Pick the execution frequency, then assign the item to your Blueprint(s).

If a configuration value still holds an `[INSERT_…]` placeholder, the audit fails with "not configured" and the remediation refuses to act. A half-configured item therefore shows up as failing instead of doing something unexpected.

## The 13 library items

| Library item | Enforces | Configure | Suggested frequency | Ported from |
|---|---|---|---|---|
| [least-privilege-admins](custom-scripts/least-privilege-admins) | No local admins except an allow-list. Won't run if that would leave the Mac without an admin. | `KEEP_ADMINS` | Daily | `admin-group-membership.sh` + `demote-local-admins.sh` |
| [restart-reminder](custom-scripts/restart-reminder) | Prompts users to restart after N days up (Later / in 1 hour / now). | `MAX_UPTIME_DAYS`, dialog text | Daily | `uptime-days.sh` + `uptime-restart-prompt.sh` |
| [remove-microsoft-autoupdate](custom-scripts/remove-microsoft-autoupdate) | MAU stays removed where Office is patched centrally. | — | Daily | `microsoft-autoupdate-present.sh` + `remove-microsoft-autoupdate.sh` |
| [remove-banned-wifi-networks](custom-scripts/remove-banned-wifi-networks) | Guest/IoT networks aren't saved on corporate Macs. | `BANNED_SSIDS` | Daily | `preferred-wifi-networks.sh` + `remove-preferred-wifi-network.sh` |
| [bootstrap-token-escrow](custom-scripts/bootstrap-token-escrow) | Bootstrap Token is escrowed to MDM. | `ADMIN_USER`, `ADMIN_PASSWORD` ⚠️ | Daily | `bootstrap-token-status.zsh` + `escrow-bootstrap-token.zsh` |
| [it-admin-securetoken](custom-scripts/it-admin-securetoken) | The IT admin account exists and holds a SecureToken. | `ADMIN_ACCOUNT`, passwords ⚠️ | Daily | `local-admin-account-status.zsh` + `grant-securetoken.sh` |
| [disable-printer-sharing](custom-scripts/disable-printer-sharing) | Printer sharing stays off (CIS). | — | Daily | `disable-printer-sharing.sh` |
| [standard-users-add-printers](custom-scripts/standard-users-add-printers) | Standard users can add printers. | `PRINTER_GROUP` | Daily | `allow-standard-users-add-printers.sh` |
| [unlock-printing-datetime-prefs](custom-scripts/unlock-printing-datetime-prefs) | Standard users can change printer and time settings. | — | Daily | `unlock-printing-datetime-prefs.sh` |
| [reenable-printer-queues](custom-scripts/reenable-printer-queues) | Paused printer queues are cleared and re-enabled. | — | Every 15 min or daily | `reenable-printer-queues.sh` |
| [remove-macos-installers](custom-scripts/remove-macos-installers) | No leftover 12 GB+ macOS installers. | `KEEP_INSTALLER` | Daily | `remove-macos-installers.sh` |
| [remove-garageband-imovie](custom-scripts/remove-garageband-imovie) | GarageBand and iMovie stay removed. | — | Daily | `remove-garageband-imovie.sh` |
| [restrict-ssh-to-admin](custom-scripts/restrict-ssh-to-admin) | SSH is on and limited to one admin account. | `SSH_ACCOUNT` | Daily | `enable-ssh-for-admin.sh` |

### Placeholders to fill in

| Placeholder | Used by | Replace with |
|---|---|---|
| `[INSERT_ADMIN_USER]` | least-privilege-admins, bootstrap-token-escrow, it-admin-securetoken, restrict-ssh-to-admin | Your IT admin account's short name |
| `[INSERT_ADMIN_PASSWORD]` | bootstrap-token-escrow, it-admin-securetoken | That account's password ⚠️ |
| `[INSERT_TOKEN_HOLDER_USER]` / `[INSERT_TOKEN_HOLDER_PASSWORD]` | it-admin-securetoken | An account that already holds a SecureToken ⚠️ |
| `[INSERT_GUEST_WIFI_SSID]` | remove-banned-wifi-networks | The SSID(s) to remove |

> ⚠️ **Credentials:** Iru scripts have no hidden-parameter field, so anyone who can view `bootstrap-token-escrow` or `it-admin-securetoken` in the console can read the passwords in them. macOS escrows the Bootstrap Token by itself when the first SecureToken user logs in, so treat these two items as one-off clean-up tools: scope them narrowly, rotate the passwords afterwards and remove the items once the fleet is fixed.

## What changed from the Jamf versions

- **Parameters became variables.** `$4`–`$11` are replaced by a Configuration block at the top of each script, with the same placeholder checks.
- **Inventory checks became audits.** The extension attributes printed `<result>…</result>` and always exited 0. As audits they exit 1 on drift.
- **No trigger chains.** Jamf's `uptime-check.sh` called a second policy through a custom trigger; here the audit/remediation pairing does that job.
- **Restart prompt.** jamfHelper is Jamf-only, so the prompt now uses the built-in macOS dialog (`osascript`) and needs nothing installed. "Restart Now" waits one minute so the Iru agent can report the result before the Mac goes down.

## Testing done so far

- `bash -n` / `zsh -n` on all 26 scripts, and ShellCheck on the 23 Bash scripts: 0 findings.
- [`tests/run-tests.sh`](tests/run-tests.sh): a 69-check behaviour suite for Linux that replaces each macOS-only command with a fake and runs every item through compliant, drifted and unconfigured states. It covers the "never leave a Mac without an admin" guard, exact-match SSID removal, passwords containing `"`, `$` and `[`, and the SecureToken password argument. Deliberately broken copies of two scripts were caught by the suite. Run it with `bash iru/tests/run-tests.sh iru/custom-scripts`.

## Confirm before production

These details come from Kandji's documented behaviour and couldn't be re-checked against Iru's current docs:
- That Iru still runs the remediation only on a non-zero audit exit, and whether it re-runs the audit afterwards. `restart-reminder` keeps reporting a failure until the Mac actually restarts, which is intended.
- Iru's script timeout. The restart prompt waits up to `DIALOG_TIMEOUT_SECONDS` (default 1 hour); lower it if Iru stops scripts sooner.
- That the Iru agent has Full Disk Access, which `restrict-ssh-to-admin` needs for `systemsetup` on macOS 13+.
