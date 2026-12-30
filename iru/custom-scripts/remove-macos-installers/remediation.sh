#!/bin/bash
#
# Title:            Remove macOS Installers (Remediation)
# Description:      Deletes leftover "Install macOS *.app" / "Install OS X *.app"
#                   bundles from /Applications, except KEEP_INSTALLER.
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.sh fails.
#                   Exit 0 = removed; exit 1 = an installer could not be removed.
# Configuration:    KEEP_INSTALLER below. Keep it identical in audit.sh.
# Requirements:     macOS 11+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      utilities-and-maintenance/remove-macos-installers.sh
#

# Installer to leave in place, e.g. "Install macOS Sequoia.app"; empty keeps none.
KEEP_INSTALLER=""

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }

keep="${KEEP_INSTALLER:+${KEEP_INSTALLER%.app}.app}"

shopt -s nullglob
status=0
removed=0
for installer in "/Applications/Install macOS "*.app "/Applications/Install OS X "*.app; do
    if [[ -n "$keep" && "$(/usr/bin/basename "$installer")" == "$keep" ]]; then
        log "Keeping $installer"
        continue
    fi
    /bin/rm -rf "$installer"
    if [[ -e "$installer" ]]; then
        log "ERROR: Could not remove $installer"
        status=1
    else
        log "Removed $installer"
        removed=$((removed + 1))
    fi
done

log "Done. $removed installer(s) removed."
exit "$status"
