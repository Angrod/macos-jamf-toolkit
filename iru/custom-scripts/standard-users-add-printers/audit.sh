#!/bin/bash
#
# Title:            Standard Users Can Add Printers (Audit)
# Description:      Fails when PRINTER_GROUP isn't nested inside lpadmin, i.e. when
#                   standard users would need an admin password to add a printer.
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.sh in this folder).
# Configuration:    PRINTER_GROUP below. Keep it identical in remediation.sh.
# Suggested run:    Daily.
# Requirements:     macOS 11+.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/allow-standard-users-add-printers.sh (check step)
#

# "staff" covers all local users; "everyone" also covers directory users.
PRINTER_GROUP="staff"

if /usr/sbin/dseditgroup -o checkmember -m "$PRINTER_GROUP" lpadmin &>/dev/null; then
    echo "PASS: '$PRINTER_GROUP' is a member of lpadmin."
    exit 0
fi

echo "FAIL: '$PRINTER_GROUP' is not a member of lpadmin."
exit 1
