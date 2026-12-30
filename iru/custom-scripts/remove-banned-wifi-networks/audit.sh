#!/bin/bash
#
# Title:            Remove Banned Wi-Fi Networks (Audit)
# Description:      Fails when any SSID in BANNED_SSIDS is saved in the preferred
#                   network list of any Wi-Fi interface (e.g. a guest or IoT
#                   network corporate laptops shouldn't auto-join).
# Usage/Context:    Iru Custom Script, Audit Script. Exit 0 = compliant; exit 1 runs
#                   the Remediation Script (remediation.sh in this folder).
# Configuration:    BANNED_SSIDS below. Keep it identical in remediation.sh.
# Suggested run:    Daily.
# Requirements:     macOS 11+.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/extension-attributes/preferred-wifi-networks.sh
#

# One SSID per entry, e.g. ("Guest Wi-Fi" "Office IoT")
BANNED_SSIDS=("[INSERT_GUEST_WIFI_SSID]")

for ssid in "${BANNED_SSIDS[@]}"; do
    if [[ -z "$ssid" || "$ssid" == "[INSERT_"* ]]; then
        echo "FAIL: BANNED_SSIDS is not configured."
        exit 1
    fi
done

wifiDevices=$(/usr/sbin/networksetup -listallhardwareports | /usr/bin/awk '/Hardware Port: (Wi-Fi|AirPort)/ { getline; print $2 }')
if [[ -z "$wifiDevices" ]]; then
    echo "PASS: no Wi-Fi interface."
    exit 0
fi

found=()
while IFS= read -r device; do
    saved=$(/usr/sbin/networksetup -listpreferredwirelessnetworks "$device" 2>/dev/null | /usr/bin/sed '1d; s/^[[:space:]]*//')
    for ssid in "${BANNED_SSIDS[@]}"; do
        if /usr/bin/grep -Fxq -- "$ssid" <<< "$saved"; then
            found+=("'$ssid' on $device")
        fi
    done
done <<< "$wifiDevices"

if (( ${#found[@]} > 0 )); then
    echo "FAIL: banned network(s) saved: ${found[*]}"
    exit 1
fi

echo "PASS: no banned networks saved."
exit 0
