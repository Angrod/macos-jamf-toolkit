#!/bin/bash
#
# Title:            Re-enable Printer Queues (Remediation)
# Description:      Cancels stuck jobs on paused (disabled) printer queues and
#                   re-enables them, then checks none are still paused.
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.sh fails.
#                   Exit 0 = all queues enabled; exit 1 = some still paused.
# Configuration:    None.
# Requirements:     macOS 11+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/reenable-printer-queues.sh
#

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }

disabledPrinters=$(/usr/bin/lpstat -p 2>/dev/null | /usr/bin/awk '/disabled/ { print $2 }')

if [[ -z "$disabledPrinters" ]]; then
    log "No disabled printer queues found."
    exit 0
fi

while IFS= read -r printer; do
    /usr/bin/cancel -a "$printer"
    /usr/sbin/cupsenable "$printer"
    log "Cleared and re-enabled $printer"
done <<< "$disabledPrinters"

stillDisabled=$(/usr/bin/lpstat -p 2>/dev/null | /usr/bin/awk '/disabled/ { print $2 }')
if [[ -n "$stillDisabled" ]]; then
    log "ERROR: Still disabled: $stillDisabled"
    exit 1
fi

log "All printer queues enabled."
exit 0
