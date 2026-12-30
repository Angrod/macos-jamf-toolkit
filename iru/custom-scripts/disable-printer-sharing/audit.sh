#!/bin/bash
#
# Title:            Disable Printer Sharing (Audit)
# Description:      Fails when CUPS printer sharing is turned on (a CIS benchmark item).
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.sh in this folder).
# Configuration:    None.
# Suggested run:    Daily.
# Requirements:     macOS 11+.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/disable-printer-sharing.sh (check step)
#

if /usr/sbin/cupsctl | /usr/bin/grep -q "_share_printers=0"; then
    echo "PASS: printer sharing is off."
    exit 0
fi

echo "FAIL: printer sharing is on."
exit 1
