#!/bin/bash
#
# Title:            Remove GarageBand and iMovie (Remediation)
# Description:      Removes GarageBand (plus its multi-GB sound library) and iMovie
#                   to reclaim disk space on managed Macs that don't need them.
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.sh fails.
#                   Exit 0 = removed; exit 1 = something could not be removed.
# Configuration:    None. Keep the target list identical in audit.sh.
# Requirements:     macOS 11+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/remove-garageband-imovie.sh
#

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }

targets=(
    "/Applications/GarageBand.app"
    "/Library/Application Support/GarageBand"
    "/Library/Application Support/Logic"
    "/Applications/iMovie.app"
)

status=0
for target in "${targets[@]}"; do
    [[ -e "$target" ]] || continue
    /bin/rm -rf "$target"
    if [[ -e "$target" ]]; then
        log "ERROR: Could not remove $target"
        status=1
    else
        log "Removed $target"
    fi
done

exit "$status"
