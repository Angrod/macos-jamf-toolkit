#!/bin/bash
#
# Title:            Remove Microsoft AutoUpdate (Remediation)
# Description:      Quits and removes Microsoft AutoUpdate (MAU 2.0). Office will no
#                   longer update itself afterwards, so patch it centrally.
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.sh fails.
#                   Exit 0 = removed; exit 1 = could not remove.
# Configuration:    None.
# Requirements:     macOS 11+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/remove-microsoft-autoupdate.sh
#

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }

mauDir="/Library/Application Support/Microsoft/MAU2.0"

if [[ ! -d "$mauDir" ]]; then
    log "MAU 2.0 not found. Nothing to do."
    exit 0
fi

/usr/bin/pkill -x "Microsoft AutoUpdate" &>/dev/null
/usr/bin/pkill -x "Microsoft Update Assistant" &>/dev/null

/bin/rm -rf "$mauDir"
if [[ -d "$mauDir" ]]; then
    log "ERROR: Could not remove $mauDir"
    exit 1
fi

log "Microsoft AutoUpdate removed."
exit 0
