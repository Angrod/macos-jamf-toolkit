#!/bin/bash
#
# Title:            Iru Custom Script behaviour tests
# Description:      Runs every audit/remediation pair in iru/custom-scripts through
#                   compliant, drifted and unconfigured states on Linux. macOS-only
#                   commands (dscl, dseditgroup, networksetup, profiles, sysadminctl,
#                   osascript, shutdown...) are replaced by fakes whose state lives in a
#                   temp folder; /Applications, /Library and /private/tmp are
#                   redirected into a fake root. Proves control flow, exit codes and
#                   safety guards, not real macOS behaviour.
# Usage/Context:    Developer test, run on Linux with GNU sed and zsh installed:
#                     bash iru/tests/run-tests.sh iru/custom-scripts
# Requirements:     Linux, bash, zsh, GNU coreutils/sed.
# Author:           Angrod (https://github.com/Angrod)
#
# shellcheck disable=SC2016  # fake-command bodies are single-quoted on purpose: $ST expands when they run
SRC=$(cd "$1" && pwd)
BASE=$(mktemp -d)
STUB="$BASE/stub"; mkdir -p "$STUB"
pass=0; fail=0; failures=()

STUBBED="dscl dseditgroup sysctl networksetup cupsctl lpstat cancel cupsenable profiles expect sysadminctl systemsetup security defaults scutil id launchctl sudo osascript shutdown pkill"

# ---------------------------------------------------------------- stubs
mk() { printf '#!/bin/bash\n%s\n' "$2" > "$STUB/$1"; chmod +x "$STUB/$1"; }
mk dscl '
case "$2 $3" in
  "-list /Users") cat "$ST/users" ;;
  "-read /Users/"*)
    u=${3#/Users/}; awk "{print \$1}" "$ST/users" | grep -qx "$u" || exit 56
    case "$4" in IsHidden) [[ -f "$ST/hidden_$u" ]] && echo "IsHidden: 1" || exit 1 ;; *) echo "$4: $u" ;; esac ;;
  "-read /Groups/admin") [[ -s "$ST/nested" ]] && echo "NestedGroups: $(cat "$ST/nested")" || exit 1 ;;
  "-read /Groups/com.apple.access_ssh") [[ -s "$ST/group_ssh" ]] && echo "GroupMembership: $(paste -sd " " "$ST/group_ssh")" || exit 1 ;;
esac'
mk dseditgroup '
op=""; m=""; a=""; d=""; while [[ $# -gt 1 ]]; do case "$1" in -o) op=$2; shift 2;; -m) m=$2; shift 2;; -a) a=$2; shift 2;; -d) d=$2; shift 2;; -n|-t) shift 2;; *) shift;; esac; done
g=$1; [[ $g == com.apple.access_ssh ]] && g=ssh; f="$ST/group_$g"
case "$op" in
  checkmember) grep -qx "$m" "$f" 2>/dev/null ;;
  edit) [[ -n $a ]] && echo "$a" >> "$f"; [[ -n $d ]] && { grep -vx "$d" "$f" > "$f.t"; mv "$f.t" "$f"; echo "demoted $d" >> "$ST/log"; }; true ;;
  delete) rm -f "$f" ;;
  create) : > "$f" ;;
esac'
mk sysctl 'echo "{ sec = $(cat "$ST/boot"), usec = 0 } Mon Dec 28 10:00:00 2026"'
mk networksetup '
case "$1" in
  -listallhardwareports) [[ -f "$ST/wifi" ]] && printf "Hardware Port: Wi-Fi\nDevice: en0\nEthernet Address: aa\n" ;;
  -listpreferredwirelessnetworks) echo "Preferred networks on $2:"; sed "s/^/\t/" "$ST/ssids" ;;
  -removepreferredwirelessnetwork) grep -vxF -- "$3" "$ST/ssids" > "$ST/ssids.t"; mv "$ST/ssids.t" "$ST/ssids" ;;
esac'
mk cupsctl '[[ "$1" == --no-share-printers ]] && { echo 0 > "$ST/share"; exit 0; }; echo "_share_printers=$(cat "$ST/share")"'
mk lpstat 'while read -r n s; do [[ $s == disabled ]] && echo "printer $n disabled since today -" || echo "printer $n is idle.  enabled since today"; done < "$ST/printers"'
mk cancel 'echo "cancel $*" >> "$ST/log"'
mk cupsenable 'sed -i "s/^$1 disabled$/$1 enabled/" "$ST/printers"'
mk profiles 'echo "profiles: Bootstrap Token supported on server: $(cat "$ST/bt_supported")"; echo "profiles: Bootstrap Token escrowed to server: $(cat "$ST/bt_escrowed")"'
mk expect 'cat > /dev/null; [[ "$BT_USER" == "$(cat "$ST/bt_user")" && "$BT_PASS" == "$(cat "$ST/bt_pass")" ]] && echo YES > "$ST/bt_escrowed"; true'
mk sysadminctl '
case "$1" in
  -secureTokenStatus) [[ -f "$ST/token_$2" ]] && echo "Secure token is ENABLED for user $2" >&2 || echo "Secure token is DISABLED for user $2" >&2 ;;
  -secureTokenOn) u=$2 p=$4 a=$6 ap=$8; echo "sysadminctl target=$u pass=$p admin=$a" >> "$ST/log"
    [[ $p == "$(cat "$ST/pass_$u" 2>/dev/null)" && $ap == "$(cat "$ST/pass_$a" 2>/dev/null)" && -f "$ST/token_$a" ]] && touch "$ST/token_$u" ;;
esac; true'
mk systemsetup '[[ "$1" == -getremotelogin ]] && { echo "Remote Login: $(cat "$ST/remote")"; exit 0; }; [[ "$2" == -setremotelogin ]] && echo On > "$ST/remote"'
mk security '
case "$1 $2" in
  "authorizationdb read") echo "RIGHT=$3"; if [[ -f "$ST/shared_$3" ]]; then echo "shared=$(cat "$ST/shared_$3")"; fi ;;
  "authorizationdb write") grep -q "^shared=1" && echo 1 > "$ST/shared_$3" ;;
esac'
mk defaults '
case "$1" in
  read) v=$(grep "^shared=" "$2" | tail -1 | cut -d= -f2); [[ -n $v ]] && echo "$v" || exit 1 ;;
  write) echo "shared=1" >> "$2" ;;
esac'
mk scutil 'cat > /dev/null; [[ -s "$ST/console_user" ]] && echo "  Name : $(cat "$ST/console_user")" || echo "  Name : loginwindow"'
mk id '[[ "$1" == -u ]] && { echo 501; exit 0; }; awk "{print \$1}" "$ST/users" | grep -qx "$1"'
mk launchctl 'shift 2; exec "$@"'
mk sudo 'shift 2; exec "$@"'
mk osascript 'printf "%s\n" "$@" > "$ST/osascript_args"; cat "$ST/dialog_choice"'
mk shutdown 'echo "shutdown $*" >> "$ST/log"'
mk pkill 'exit 1'

# ---------------------------------------------------------------- harness
# prep <item/file>: copy a script with macOS paths redirected; prints the copy's path
prep() {
    local out="$BASE/run/$1"; mkdir -p "$(dirname "$out")"
    local expr=""
    for c in $STUBBED; do expr+="s#/usr/sbin/$c\\b#$STUB/$c#g; s#/usr/bin/$c\\b#$STUB/$c#g; s#/sbin/$c\\b#$STUB/$c#g; s#/bin/$c\\b#$STUB/$c#g; "; done
    expr+="s#/Applications#$ROOT/Applications#g; s#/Library/#$ROOT/Library/#g; s#/private/tmp#$ROOT/tmp#g"
    sed -E "$expr" "$SRC/$1" > "$out"
    echo "$out"
}
fresh() { ST=$(mktemp -d "$BASE/st.XXXX"); ROOT=$(mktemp -d "$BASE/root.XXXX"); export ST ROOT; mkdir -p "$ROOT/Applications" "$ROOT/Library/Application Support" "$ROOT/tmp"; : > "$ST/log"; }
setvar() { sed -i -E "s#^$2=.*#$2=$3#" "$1"; }   # setvar <script copy> VAR 'value'
run() { local f=$1; shift; case "$f" in *.zsh) zsh "$f" "$@";; *) bash "$f" "$@";; esac > "$ST/out" 2>&1; echo $?; }
check() { # check <name> <expected rc> <actual rc> [grep pattern in $ST/out|log]
    if [[ "$2" == "$3" ]] && { [[ -z "$4" ]] || grep -qE -- "$4" "$ST/out" "$ST/log"; }; then pass=$((pass+1)); echo "  ok   $1"
    else fail=$((fail+1)); failures+=("$1 (want rc $2, got $3${4:+, pattern: $4})"); echo "  FAIL $1 (rc=$3)"; sed 's/^/       | /' "$ST/out"; fi
}

echo "least-privilege-admins"
fresh; A=$(prep least-privilege-admins/audit.sh); R=$(prep least-privilege-admins/remediation.sh)
check "audit refuses unconfigured placeholder" 1 "$(run "$A")" "not configured"
check "remediation refuses unconfigured placeholder" 1 "$(run "$R")" "not configured"
setvar "$A" KEEP_ADMINS '"it-admin"'; setvar "$R" KEEP_ADMINS '"it-admin"'
printf 'root 0\n_svc 200\nit-admin 501\nalice 502\nbob 503\n' > "$ST/users"; printf 'root\nit-admin\nalice\n' > "$ST/group_admin"
check "audit flags alice as unexpected admin" 1 "$(run "$A")" "unexpected admin\(s\): alice$"
: > "$ST/log"; grep -vx it-admin "$ST/group_admin" > "$ST/g"; mv "$ST/g" "$ST/group_admin"
check "remediation aborts when no kept account is admin" 1 "$(run "$R")" "Aborting"
if grep -q demoted "$ST/log"; then check "nobody demoted when aborting" 0 1; else check "nobody demoted when aborting" 0 0; fi
echo it-admin >> "$ST/group_admin"
check "remediation demotes alice only" 0 "$(run "$R")" "demoted alice"
grep -qx it-admin "$ST/group_admin" && grep -qx root "$ST/group_admin"; check "it-admin and root (UID<500) keep admin" 0 $?
check "audit passes after remediation" 0 "$(run "$A")" "PASS"
setvar "$A" KEEP_ADMINS '"it-admin, helpdesk"'; echo helpdesk 504 >> "$ST/users"; echo helpdesk >> "$ST/group_admin"
check "comma list with spaces is honoured" 0 "$(run "$A")" "PASS"
echo "staff-group" > "$ST/nested"
check "nested groups reported as INFO" 0 "$(run "$A")" "INFO: admin group contains nested"

echo "restart-reminder"
fresh; A=$(prep restart-reminder/audit.sh); R=$(prep restart-reminder/remediation.sh)
echo $(( $(date +%s) - 8*86400 )) > "$ST/boot"; check "audit fails at 8 days (limit 7)" 1 "$(run "$A")" "up 8 day"
echo $(( $(date +%s) - 2*86400 )) > "$ST/boot"; check "audit passes at 2 days" 0 "$(run "$A")" "PASS"
check "remediation skips with nobody logged in" 0 "$(run "$R")" "No user logged in"
echo alice > "$ST/console_user"; echo "Restart Now" > "$ST/dialog_choice"
check "Restart Now schedules shutdown -r +1" 0 "$(run "$R")" "shutdown -r \+1"
: > "$ST/log"; echo "Restart in 1 Hour" > "$ST/dialog_choice"; check "1 Hour schedules shutdown -r +60" 0 "$(run "$R")" "shutdown -r \+60"
: > "$ST/log"; echo "Later" > "$ST/dialog_choice"; run "$R" >/dev/null; ! grep -q shutdown "$ST/log"; check "Later does not restart" 0 $?
setvar "$R" DIALOG_TITLE "'It\\\"s \"quoted\"'"; run "$R" >/dev/null
grep -q 'with title \\"' "$ST/osascript_args" || grep -q 'quoted\\"' "$ST/osascript_args"; check "quotes in title are escaped for AppleScript" 0 $?
grep -q 'over a week' "$ST/osascript_args" && ! grep -qx 'Please save your work and restart.\\" with title.*' "$ST/osascript_args"; check "multi-line message passed as one AppleScript string" 0 $?

echo "remove-microsoft-autoupdate"
fresh; A=$(prep remove-microsoft-autoupdate/audit.sh); R=$(prep remove-microsoft-autoupdate/remediation.sh)
check "audit passes when MAU absent" 0 "$(run "$A")" "PASS"
mkdir -p "$ROOT/Library/Application Support/Microsoft/MAU2.0/Microsoft AutoUpdate.app"
check "audit fails when MAU present" 1 "$(run "$A")" "FAIL"
check "remediation removes MAU" 0 "$(run "$R")" "removed"
check "audit passes after remediation" 0 "$(run "$A")" "PASS"

echo "remove-banned-wifi-networks"
fresh; A=$(prep remove-banned-wifi-networks/audit.sh); R=$(prep remove-banned-wifi-networks/remediation.sh)
check "audit refuses unconfigured placeholder" 1 "$(run "$A")" "not configured"
setvar "$A" BANNED_SSIDS '("Guest Wi-Fi" "Office IoT")'; setvar "$R" BANNED_SSIDS '("Guest Wi-Fi" "Office IoT")'
check "audit passes with no Wi-Fi interface" 0 "$(run "$A")" "no Wi-Fi"
touch "$ST/wifi"; printf 'Corp\nGuest Wi-Fi\nGuest Wi-Fi 5G\n' > "$ST/ssids"
check "audit flags exact banned SSID only" 1 "$(run "$A")" "'Guest Wi-Fi' on en0$"
check "remediation removes banned SSID" 0 "$(run "$R")" "'Guest Wi-Fi' is not saved"
grep -qx "Guest Wi-Fi 5G" "$ST/ssids" && grep -qx Corp "$ST/ssids"; check "similar and allowed SSIDs left alone" 0 $?
check "audit passes after remediation" 0 "$(run "$A")" "PASS"

echo "bootstrap-token-escrow"
fresh; A=$(prep bootstrap-token-escrow/audit.zsh); R=$(prep bootstrap-token-escrow/remediation.zsh)
echo YES > "$ST/bt_supported"; echo NO > "$ST/bt_escrowed"
check "audit fails when not escrowed" 1 "$(run "$A")" "not escrowed"
check "remediation refuses unconfigured placeholders" 1 "$(run "$R")" "not configured"
setvar "$R" ADMIN_USER '"it-admin"'; setvar "$R" ADMIN_PASSWORD "'p@ss \"w\$rd [x]'"
echo it-admin > "$ST/bt_user"; printf '%s' 'p@ss "w$rd [x]' > "$ST/bt_pass"
check "remediation escrows (password with quote, \$ and [ passed intact)" 0 "$(run "$R")" "escrowed to MDM"
check "audit passes after remediation" 0 "$(run "$A")" "PASS"
echo NO > "$ST/bt_supported"; echo NO > "$ST/bt_escrowed"
check "audit reports unsupported server" 1 "$(run "$A")" "no Bootstrap Token support"

echo "it-admin-securetoken"
fresh; A=$(prep it-admin-securetoken/audit.zsh); R=$(prep it-admin-securetoken/remediation.sh)
check "audit refuses unconfigured placeholder" 1 "$(run "$A")" "not configured"
for f in "$A" "$R"; do setvar "$f" ADMIN_ACCOUNT '"it-admin"'; done
printf 'alice 501\n' > "$ST/users"
check "audit fails when account missing" 1 "$(run "$A")" "does not exist"
check "remediation refuses unconfigured passwords" 1 "$(run "$R")" "not configured"
setvar "$R" ADMIN_PASSWORD '"AdminPw1"'; setvar "$R" TOKEN_HOLDER '"alice"'; setvar "$R" TOKEN_HOLDER_PASSWORD '"AlicePw2"'
check "remediation won't create a missing account" 1 "$(run "$R")" "does not exist"
echo "it-admin 502" >> "$ST/users"; touch "$ST/hidden_it-admin"
check "audit fails when token missing (reports hidden)" 1 "$(run "$A")" "\(hidden\) but has no SecureToken"
echo AdminPw1 > "$ST/pass_it-admin"; echo AlicePw2 > "$ST/pass_alice"; touch "$ST/token_alice"
check "remediation grants token" 0 "$(run "$R")" "SecureToken granted"
grep -q "pass=AdminPw1 admin=alice" "$ST/log"; check "password (not username) passed to -password" 0 $?
check "audit passes after remediation" 0 "$(run "$A")" "PASS"

echo "disable-printer-sharing"
fresh; A=$(prep disable-printer-sharing/audit.sh); R=$(prep disable-printer-sharing/remediation.sh)
echo 1 > "$ST/share"; check "audit fails when sharing on" 1 "$(run "$A")" "on"
check "remediation turns sharing off" 0 "$(run "$R")" "disabled"
check "audit passes after remediation" 0 "$(run "$A")" "PASS"

echo "standard-users-add-printers"
fresh; A=$(prep standard-users-add-printers/audit.sh); R=$(prep standard-users-add-printers/remediation.sh)
: > "$ST/group_lpadmin"; check "audit fails when staff not in lpadmin" 1 "$(run "$A")" "not a member"
check "remediation adds staff" 0 "$(run "$R")" "Added group 'staff'"
check "audit passes after remediation" 0 "$(run "$A")" "PASS"

echo "unlock-printing-datetime-prefs"
fresh; A=$(prep unlock-printing-datetime-prefs/audit.sh); R=$(prep unlock-printing-datetime-prefs/remediation.sh)
echo 1 > "$ST/shared_system.preferences.printing"
check "audit fails when datetime still locked" 1 "$(run "$A")" "system.preferences.datetime$"
check "remediation unlocks both" 0 "$(run "$R")" "Unlocked system.preferences.datetime"
check "audit passes after remediation" 0 "$(run "$A")" "PASS"
[[ -z "$(ls -A "$ROOT/tmp")" ]]; check "temp files cleaned up" 0 $?

echo "reenable-printer-queues"
fresh; A=$(prep reenable-printer-queues/audit.sh); R=$(prep reenable-printer-queues/remediation.sh)
printf 'Lobby enabled\nFloor2 disabled\n' > "$ST/printers"
check "audit flags paused queue" 1 "$(run "$A")" "Floor2"
check "remediation re-enables queue" 0 "$(run "$R")" "re-enabled Floor2"
check "audit passes after remediation" 0 "$(run "$A")" "PASS"

echo "remove-macos-installers"
fresh; A=$(prep remove-macos-installers/audit.sh); R=$(prep remove-macos-installers/remediation.sh)
check "audit passes with no installers" 0 "$(run "$A")" "PASS"
mkdir -p "$ROOT/Applications/Install macOS Ventura.app" "$ROOT/Applications/Install macOS Sequoia.app" "$ROOT/Applications/Install OS X El Capitan.app"
for f in "$A" "$R"; do setvar "$f" KEEP_INSTALLER '"Install macOS Sequoia"'; done
check "audit flags all but the kept installer" 1 "$(run "$A")" "installer\\(s\\): Install macOS Ventura.app Install OS X El Capitan.app$"
! grep -q Sequoia "$ST/out"; check "kept installer not reported" 0 $?
check "remediation removes two installers" 0 "$(run "$R")" "2 installer\(s\) removed"
[[ -d "$ROOT/Applications/Install macOS Sequoia.app" ]]; check "kept installer still present" 0 $?
check "audit passes after remediation" 0 "$(run "$A")" "PASS"

echo "remove-garageband-imovie"
fresh; A=$(prep remove-garageband-imovie/audit.sh); R=$(prep remove-garageband-imovie/remediation.sh)
mkdir -p "$ROOT/Applications/GarageBand.app" "$ROOT/Library/Application Support/GarageBand"
check "audit flags GarageBand" 1 "$(run "$A")" "GarageBand"
check "remediation removes it" 0 "$(run "$R")" "Removed"
check "audit passes after remediation" 0 "$(run "$A")" "PASS"

echo "restrict-ssh-to-admin"
fresh; A=$(prep restrict-ssh-to-admin/audit.sh); R=$(prep restrict-ssh-to-admin/remediation.sh)
check "audit refuses unconfigured placeholder" 1 "$(run "$A")" "not configured"
for f in "$A" "$R"; do setvar "$f" SSH_ACCOUNT '"it-admin"'; done
printf 'it-admin 501\nalice 502\n' > "$ST/users"; echo Off > "$ST/remote"
check "audit fails when Remote Login off" 1 "$(run "$A")" "not on"
echo On > "$ST/remote"; check "audit fails with no access group" 1 "$(run "$A")" "missing or empty"
printf 'it-admin\nalice\n' > "$ST/group_ssh"; check "audit fails with extra member" 1 "$(run "$A")" "it-admin alice"
echo Off > "$ST/remote"; check "remediation enables and restricts" 0 "$(run "$R")" "restricted to 'it-admin'"
check "audit passes after remediation" 0 "$(run "$A")" "PASS"

echo; echo "RESULT: $pass passed, $fail failed"
for f in "${failures[@]}"; do echo "  - $f"; done
rm -rf "$BASE"
[[ $fail -eq 0 ]]
