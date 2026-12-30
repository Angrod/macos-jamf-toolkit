#!/bin/bash
#
# Title:            Restart Reminder (Audit)
# Description:      Fails when the Mac has been running for MAX_UPTIME_DAYS or more,
#                   which triggers the restart prompt in remediation.sh. Replaces
#                   the Jamf two-policy chain (uptime-check.sh calling a trigger).
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.sh in this folder).
# Configuration:    MAX_UPTIME_DAYS below.
# Suggested run:    Daily. The item keeps reporting a failure until the Mac
#                   restarts, which is the signal you want in the console.
# Requirements:     macOS 11+.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/extension-attributes/uptime-days.sh
#

MAX_UPTIME_DAYS=7

bootEpoch=$(/usr/sbin/sysctl -n kern.boottime | /usr/bin/awk -F'[ ,]' '{ print $4 }')
if [[ ! "$bootEpoch" =~ ^[0-9]+$ ]]; then
    echo "PASS: could not read the boot time; skipping this run."
    exit 0
fi

uptimeDays=$(( ($(/bin/date +%s) - bootEpoch) / 86400 ))

if (( uptimeDays >= MAX_UPTIME_DAYS )); then
    echo "FAIL: up $uptimeDays day(s); limit is $MAX_UPTIME_DAYS."
    exit 1
fi

echo "PASS: up $uptimeDays day(s); limit is $MAX_UPTIME_DAYS."
exit 0
