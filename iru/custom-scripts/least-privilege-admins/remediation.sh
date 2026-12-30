#!/bin/bash
#
# Title:            Least-Privilege Admins (Remediation)
# Description:      Removes admin rights from every local user (UID 500-999) except
#                   the accounts in KEEP_ADMINS. Refuses to run unless at least one
#                   kept account is currently an admin, so a Mac can never be left
#                   with no administrator.
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.sh fails.
#                   Exit 0 = fixed; exit 1 = could not fix.
# Configuration:    KEEP_ADMINS below. Keep it identical in audit.sh.
# Requirements:     macOS 11+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      utilities-and-maintenance/demote-local-admins.sh
#

# Comma-separated accounts allowed to stay admin, e.g. "it-admin,helpdesk"
KEEP_ADMINS="[INSERT_ADMIN_USER]"

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }

if [[ -z "$KEEP_ADMINS" || "$KEEP_ADMINS" == *"[INSERT_"* ]]; then
    log "ERROR: KEEP_ADMINS is not configured."
    exit 1
fi
IFS=',' read -r -a keepAccounts <<< "${KEEP_ADMINS// /}"

is_admin() { /usr/sbin/dseditgroup -o checkmember -m "$1" admin &>/dev/null; }
is_kept() {
    local kept
    for kept in "${keepAccounts[@]}"; do
        [[ "$1" == "$kept" ]] && return 0
    done
    return 1
}

keptAdminFound=false
for kept in "${keepAccounts[@]}"; do
    is_admin "$kept" && keptAdminFound=true
done
if ! $keptAdminFound; then
    log "ERROR: None of [$KEEP_ADMINS] is currently an admin. Aborting so the Mac keeps an administrator."
    exit 1
fi

status=0
demoted=0
while read -r user uid; do
    (( uid >= 500 && uid < 1000 )) || continue
    is_kept "$user" && continue
    is_admin "$user" || continue
    if /usr/sbin/dseditgroup -o edit -n /Local/Default -d "$user" -t user admin; then
        log "Removed admin rights from $user"
        demoted=$((demoted + 1))
    else
        log "ERROR: Could not demote $user"
        status=1
    fi
done < <(/usr/bin/dscl . -list /Users UniqueID)

log "Done. $demoted account(s) demoted."
exit "$status"
