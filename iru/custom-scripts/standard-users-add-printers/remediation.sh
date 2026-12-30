#!/bin/bash
#
# Title:            Standard Users Can Add Printers (Remediation)
# Description:      Nests PRINTER_GROUP inside lpadmin so standard users can add
#                   printers without an admin password.
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.sh fails.
#                   Exit 0 = added; exit 1 = could not add.
# Configuration:    PRINTER_GROUP below. Keep it identical in audit.sh.
# Requirements:     macOS 11+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/allow-standard-users-add-printers.sh
#

# "staff" covers all local users; "everyone" also covers directory users.
PRINTER_GROUP="staff"

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }

if /usr/sbin/dseditgroup -o checkmember -m "$PRINTER_GROUP" lpadmin &>/dev/null; then
    log "'$PRINTER_GROUP' is already a member of lpadmin. Nothing to do."
    exit 0
fi

if /usr/sbin/dseditgroup -o edit -n /Local/Default -a "$PRINTER_GROUP" -t group lpadmin; then
    log "Added group '$PRINTER_GROUP' to lpadmin."
    exit 0
fi

log "ERROR: Failed to add group '$PRINTER_GROUP' to lpadmin."
exit 1
