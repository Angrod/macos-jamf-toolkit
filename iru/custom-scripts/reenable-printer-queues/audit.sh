#!/bin/bash
#
# Title:            Re-enable Printer Queues (Audit)
# Description:      Fails when CUPS has paused (disabled) any printer queue, so
#                   "printer is paused" problems get fixed before they become tickets.
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.sh in this folder).
# Configuration:    None.
# Suggested run:    Every 15 minutes or daily.
# Requirements:     macOS 11+.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/reenable-printer-queues.sh (check step)
#

disabledPrinters=$(/usr/bin/lpstat -p 2>/dev/null | /usr/bin/awk '/disabled/ { print $2 }')

if [[ -n "$disabledPrinters" ]]; then
    echo "FAIL: paused printer queue(s): $(echo "$disabledPrinters" | /usr/bin/paste -sd ' ' -)"
    exit 1
fi

echo "PASS: no paused printer queues."
exit 0
