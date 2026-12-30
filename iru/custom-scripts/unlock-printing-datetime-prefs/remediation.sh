#!/bin/bash
#
# Title:            Unlock Printing and Date & Time Settings (Remediation)
# Description:      Lets standard users change printer and Date & Time settings
#                   without an admin password, by marking those two authorization
#                   rights as "shared".
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.sh fails.
#                   Exit 0 = both rights updated; exit 1 = at least one failed.
# Configuration:    None.
# Requirements:     macOS 11+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/unlock-printing-datetime-prefs.sh
#

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }

workDir=$(/usr/bin/mktemp -d /private/tmp/authdb.XXXXXX)
trap '/bin/rm -rf "$workDir"' EXIT

status=0
for right in system.preferences.printing system.preferences.datetime; do
    rightPlist="$workDir/$right.plist"
    if ! /usr/bin/security authorizationdb read "$right" > "$rightPlist" 2>/dev/null; then
        log "ERROR: Could not read $right"
        status=1
        continue
    fi
    /usr/bin/defaults write "$rightPlist" shared -bool true
    if /usr/bin/security authorizationdb write "$right" < "$rightPlist" 2>/dev/null; then
        log "Unlocked $right for standard users."
    else
        log "ERROR: Could not write $right"
        status=1
    fi
done

exit "$status"
