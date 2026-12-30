#!/bin/bash
#
# Title:            Remove Banned Wi-Fi Networks (Remediation)
# Description:      Removes every SSID in BANNED_SSIDS from the preferred network
#                   list of every Wi-Fi interface, then checks they are gone.
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.sh fails.
#                   Exit 0 = all removed; exit 1 = something is still saved.
# Configuration:    BANNED_SSIDS below. Keep it identical in audit.sh.
# Requirements:     macOS 11+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Ported from:      jamf/policy-scripts/remove-preferred-wifi-network.sh
#

# One SSID per entry, e.g. ("Guest Wi-Fi" "Office IoT")
BANNED_SSIDS=("[INSERT_GUEST_WIFI_SSID]")

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }

for ssid in "${BANNED_SSIDS[@]}"; do
    if [[ -z "$ssid" || "$ssid" == "[INSERT_"* ]]; then
        log "ERROR: BANNED_SSIDS is not configured."
        exit 1
    fi
done

wifiDevices=$(/usr/sbin/networksetup -listallhardwareports | /usr/bin/awk '/Hardware Port: (Wi-Fi|AirPort)/ { getline; print $2 }')
if [[ -z "$wifiDevices" ]]; then
    log "No Wi-Fi interface found. Nothing to do."
    exit 0
fi

status=0
while IFS= read -r device; do
    for ssid in "${BANNED_SSIDS[@]}"; do
        /usr/sbin/networksetup -removepreferredwirelessnetwork "$device" "$ssid" &>/dev/null
        saved=$(/usr/sbin/networksetup -listpreferredwirelessnetworks "$device" 2>/dev/null | /usr/bin/sed '1d; s/^[[:space:]]*//')
        if /usr/bin/grep -Fxq -- "$ssid" <<< "$saved"; then
            log "ERROR: '$ssid' is still saved on $device"
            status=1
        else
            log "'$ssid' is not saved on $device"
        fi
    done
done <<< "$wifiDevices"

exit "$status"
