#!/bin/bash
#
# Title:            Least-Privilege Admins (Audit)
# Description:      Fails when a local user (UID 500-999) is in the admin group but
#                   isn't on the KEEP_ADMINS allow-list. Also reports nested groups
#                   inside admin, which this item doesn't change.
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.sh in this folder).
# Configuration:    KEEP_ADMINS below. Keep it identical in remediation.sh.
# Suggested run:    Daily (or every 15 minutes for tighter enforcement).
# Requirements:     macOS 11+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/extension-attributes/admin-group-membership.sh
#

# Comma-separated accounts allowed to stay admin, e.g. "it-admin,helpdesk"
KEEP_ADMINS="[INSERT_ADMIN_USER]"

if [[ -z "$KEEP_ADMINS" || "$KEEP_ADMINS" == *"[INSERT_"* ]]; then
    echo "FAIL: KEEP_ADMINS is not configured."
    exit 1
fi
IFS=',' read -r -a keepAccounts <<< "${KEEP_ADMINS// /}"

is_kept() {
    local kept
    for kept in "${keepAccounts[@]}"; do
        [[ "$1" == "$kept" ]] && return 0
    done
    return 1
}

unexpected=()
while read -r user uid; do
    (( uid >= 500 && uid < 1000 )) || continue
    is_kept "$user" && continue
    if /usr/sbin/dseditgroup -o checkmember -m "$user" admin &>/dev/null; then
        unexpected+=("$user")
    fi
done < <(/usr/bin/dscl . -list /Users UniqueID)

nested=$(/usr/bin/dscl . -read /Groups/admin NestedGroups 2>/dev/null | /usr/bin/sed 's/^NestedGroups: *//')
if [[ -n "$nested" ]]; then
    echo "INFO: admin group contains nested groups (not changed by this item): $nested"
fi

if (( ${#unexpected[@]} > 0 )); then
    echo "FAIL: unexpected admin(s): ${unexpected[*]}"
    exit 1
fi

echo "PASS: no local admins outside [$KEEP_ADMINS]."
exit 0
