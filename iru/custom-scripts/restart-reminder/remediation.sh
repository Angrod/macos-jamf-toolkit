#!/bin/bash
#
# Title:            Restart Reminder (Remediation)
# Description:      Asks the logged-in user to restart, with "Later",
#                   "Restart in 1 Hour" and "Restart Now" buttons. Uses the built-in
#                   macOS dialog (osascript), so nothing extra has to be installed.
#                   "Restart Now" waits one minute so the Iru agent can report the
#                   result before the Mac goes down.
# Usage/Context:    Iru Custom Script, Remediation Script. Runs when audit.sh fails.
#                   Exit 0 = user was prompted (or nobody is logged in); exit 1 =
#                   a chosen restart could not be scheduled.
# Configuration:    DIALOG_TITLE, DIALOG_MESSAGE and DIALOG_TIMEOUT_SECONDS below.
# Requirements:     macOS 11+; runs as root under the Iru agent.
# Author:           Angrod (https://github.com/Angrod)
# Credits:          Restart-reminder workflow adapted from "Adam T." (2020) and the
#                   Jamf Nation uptime discussion (28361).
# Ported from:      utilities-and-maintenance/uptime-restart-prompt.sh
#

DIALOG_TITLE="IT Helpdesk"
DIALOG_MESSAGE="Your Mac hasn't been restarted in over a week. Restarting regularly keeps it running smoothly and lets security updates install.

Please save your work and restart."
DIALOG_TIMEOUT_SECONDS=3600

log() { echo "$(/bin/date '+%Y-%m-%d %H:%M:%S') | $*"; }

# Escape a value for use inside an AppleScript string literal.
as_string() {
    local s="${1//\\/\\\\}"
    s="${s//\"/\\\"}"
    echo "${s//$'\n'/\\n}"
}

currentUser=$(/usr/sbin/scutil <<< "show State:/Users/ConsoleUser" | /usr/bin/awk '/Name :/ && ! /loginwindow/ { print $3 }')
if [[ -z "$currentUser" ]]; then
    log "No user logged in. Nothing to prompt."
    exit 0
fi

title=$(as_string "$DIALOG_TITLE")
message=$(as_string "$DIALOG_MESSAGE")

choice=$(/bin/launchctl asuser "$(/usr/bin/id -u "$currentUser")" /usr/bin/sudo -u "$currentUser" /usr/bin/osascript \
    -e 'try' \
    -e "set theResult to display dialog \"$message\" with title \"$title\" buttons {\"Later\", \"Restart in 1 Hour\", \"Restart Now\"} default button \"Restart in 1 Hour\" cancel button \"Later\" with icon caution giving up after $DIALOG_TIMEOUT_SECONDS" \
    -e 'if gave up of theResult then return "Timed out"' \
    -e 'return button returned of theResult' \
    -e 'on error number -128' \
    -e 'return "Later"' \
    -e 'end try' 2>/dev/null)

case "$choice" in
    "Restart Now")
        log "$currentUser chose Restart Now. Restarting in 1 minute."
        /sbin/shutdown -r +1 || { log "ERROR: shutdown failed."; exit 1; }
        ;;
    "Restart in 1 Hour")
        log "$currentUser chose Restart in 1 Hour."
        /sbin/shutdown -r +60 || { log "ERROR: shutdown failed."; exit 1; }
        ;;
    "Timed out")
        log "The prompt timed out unanswered. The audit will ask again on its next run."
        ;;
    *)
        log "$currentUser chose Later. The audit will ask again on its next run."
        ;;
esac
exit 0
