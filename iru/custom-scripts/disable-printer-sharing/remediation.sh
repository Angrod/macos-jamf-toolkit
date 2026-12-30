#!/bin/bash
#
# Title:            Disable Printer Sharing (Remediation)
# Description:      Turns off CUPS printer sharing and checks the change took.
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.sh fails.
#                   Exit 0 = sharing off; exit 1 = still on.
# Configuration:    None.
# Requirements:     macOS 11+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/disable-printer-sharing.sh
#

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }

/usr/sbin/cupsctl --no-share-printers

if /usr/sbin/cupsctl | /usr/bin/grep -q "_share_printers=0"; then
    log "Printer sharing is disabled."
    exit 0
fi

log "ERROR: Printer sharing is still enabled."
exit 1
