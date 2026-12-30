#!/bin/bash
#
# Title:            Unlock Printing and Date & Time Settings (Audit)
# Description:      Fails when the Printing or Date & Time authorization right
#                   isn't marked "shared", i.e. when standard users still need an
#                   admin password to change those settings.
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.sh in this folder).
# Configuration:    None.
# Suggested run:    Daily (macOS updates can reset authorization rights).
# Requirements:     macOS 11+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/unlock-printing-datetime-prefs.sh (check step)
#

workDir=$(/usr/bin/mktemp -d /private/tmp/authdb.XXXXXX)
trap '/bin/rm -rf "$workDir"' EXIT

locked=()
for right in system.preferences.printing system.preferences.datetime; do
    rightPlist="$workDir/$right.plist"
    if ! /usr/bin/security authorizationdb read "$right" > "$rightPlist" 2>/dev/null; then
        locked+=("$right (unreadable)")
        continue
    fi
    if [[ "$(/usr/bin/defaults read "$rightPlist" shared 2>/dev/null)" != "1" ]]; then
        locked+=("$right")
    fi
done

if (( ${#locked[@]} > 0 )); then
    echo "FAIL: still locked for standard users: ${locked[*]}"
    exit 1
fi

echo "PASS: Printing and Date & Time are unlocked for standard users."
exit 0
