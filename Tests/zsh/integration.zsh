#!/bin/zsh -f
# End-to-end test of shell/zest.zsh: drives an interactive zsh in a pseudo-terminal
# (zsh/zpty) against `zest serve`, types, presses keys and checks the command line.
# Run with: scripts/test-zsh.sh
emulate -L zsh
zmodload zsh/zpty

zest=$1 socket=$2 root=$3
failures=0

dump=${socket:h}/buffer

# start_shell <environment> <commands to run first>
start_shell() {
  # In a file: a long line would wrap in the terminal and split READY.
  print -r -- "$2" > "${socket:h}/setup.zsh"
  zpty -d z 2>/dev/null
  zpty z "$1 ZEST_SOCKET='$socket' ZEST_GHOST_TEXT=0 HISTFILE=/dev/null PS1='%% ' TERM=xterm zsh -f -i"
  # Ctrl-X Ctrl-D writes the command line to a file, so the test can read it exactly.
  zpty -w z "source '${socket:h}/setup.zsh'; source '$root/shell/zest.zsh'; _dump() { print -rn -- \"\$BUFFER\" > '$dump' }; zle -N _dump; bindkey '^X^D' _dump; print READY"
  zpty -r z _ '*READY*READY*'
}

# check <name> <keys> <expected command line> [commands to run first]
check() {
  local name=$1 keys=$2 expected=$3
  start_shell "" "$4"
  : > "$dump"
  # One key at a time, like a person types: zle skips redraws while input is pending.
  local key
  for key in "${(@s:|:)keys}"; do
    if [[ $key == SLEEP ]]; then
      # Keep reading: zsh does not get to its prompt while its output waits.
      repeat 10; do sleep 0.1; while zpty -r -t z _ 2>/dev/null; do :; done; done
      continue
    fi
    zpty -w -n z "$key"
    sleep 0.08
    zpty -r -t z _ 2>/dev/null
  done
  sleep 0.4
  zpty -w -n z $'\x18\x04'
  sleep 0.3
  local got=$(<"$dump")
  if [[ "$got" == "$expected" ]]; then
    print "ok   $name"
  else
    print "FAIL $name: expected [$expected], got [$got]"
    (( failures++ ))
  fi
}

# Verify multiline command encoding.
if HOME="${socket:h}" \
   ZEST_SOCKET="${socket:h}/wire-unused" \
   zsh -f -i -c 'source "$1/Tests/zsh/wire-encoding.zsh" "$1"' \
   zest-wire "$root"; then
  print "ok   multiline wire encoding"
else
  print "FAIL multiline wire encoding"
  (( failures++ ))
fi

# Keys are separated by |.
check "tab inserts subcommand" "g|i|t| |c|h|e|c|"$'\t' "git checkout "
check "arrow down then tab" "g|i|t| |c|h|e|c|"$'\e[B'"|"$'\t' "git cherry-pick "
check "enter runs the line when the popup is closed" "p|r|i|n|t| |h|i|"$'\r' ""
check "enter after a space runs the command" "g|i|t| |s|t|a|t|u|s| |"$'\r' ""
# Wait out KEYTIMEOUT (0.4 s) and the app's answer to Esc (up to 0.25 s), or zle reads Esc+Tab as
# Meta-Tab, which inserts a tab.
check "escape closes the popup, so Tab does not insert" "g|i|t| |c|h|e|c|"$'\e'"|SLEEP|"$'\t' "git chec"
check "folders" "c|d| |S|o|u|r|"$'\t' "cd Sources/"
check "option" "l|s| |-|-|c|o|l|"$'\t' "ls --color="

# Lines from the history don't open the popup, so the arrows keep going through them.
up=$'\e[A' down=$'\e[B' ctrl_p=$'\x10'
past="print -s 'git checkout one'; print -s 'git ch'; print -s 'git st';"
check "up goes through the history" "$up|$up|$up" "git checkout one" "$past"
check "down goes back through the history" "$up|$up|$up|$down" "git ch" "$past"
check "up works after ctrl-p" "$ctrl_p|$up" "git ch" "$past"
check "enter runs a line from the history" "$up|$up|"$'\r' "" "$past"
check "editing a line from the history opens the popup" "$up|$up|e|c|"$'\t' "git checkout " "$past"
check "the popup opens on the next line" "$up|"$'\r'"|SLEEP|g|i|t| |c|h|e|c|"$'\t' "git checkout " "print -s 'true';"

# Commands that are not installed are not suggested. The PATH here has only system folders.
bin=${socket:h}/bin
mkdir -p $bin && print '#!/bin/sh' > $bin/kubectl && chmod +x $bin/kubectl
system="PATH=/usr/bin:/bin:/usr/sbin:/sbin;"
check "a missing command is not suggested" "k|u|b|e|c|"$'\t' "kubec" "$system"
check "an installed command is suggested" "k|u|b|e|c|"$'\t' "kubectl " "$system path+=('$bin');"
check "a function is suggested" "k|u|b|e|c|"$'\t' "kubectl " "$system kubectl() { : };"
check "a builtin is suggested" "p|u|s|h|"$'\t' "pushd " "$system"
check "a change of PATH is noticed" "a|d|d| |"$'\r'"|SLEEP|k|u|b|e|c|"$'\t' "kubectl " "$system add() { path+=('$bin') };"

# The settings that are off by default: Tab goes through the list, Ctrl-R searches the history.
print -rl -- 'git checkout main' 'docker ps -a' 'print one two' > ${socket:h}/history
more="ZEST_SOCKET='${socket}2' HISTFILE='${socket:h}/history';"
# Until zsh is at its prompt the terminal takes Ctrl-R (reprint) for itself: wait.
back=$'\e[Z' ctrl_r=$'\x12' first_ctrl_r=$'SLEEP|\x12'
check "tab goes to the next suggestion" "g|i|t| |c|h|e|c|"$'\t|\r' "git cherry-pick " "$more"
check "shift-tab goes back" "g|i|t| |c|h|e|c|"$'\t|'"$back|"$'\t|'"$back|"$'\r' "git checkout " "$more"
# Settings come from the home folder, as Zest.app writes them.
on=${socket:h}/home
mkdir -p "$on/Library/Application Support/zest"
print 'ZEST_GHOST_TEXT=0\nZEST_HISTORY_SEARCH=1' > "$on/Library/Application Support/zest/settings.zsh"
mine="mine() { BUFFER=mine }; zle -N mine; bindkey '^R' mine;"
check "ctrl-r keeps its widget by default" "$first_ctrl_r" "mine" "$more HOME='${socket:h}'; $mine"
check "ctrl-r keeps its widget after turning it off" "$first_ctrl_r" "mine" "HOME='$on'; $mine"
more+=" HOME='$on';"
check "ctrl-r finds a command" "$first_ctrl_r|c|h|e|c|k|"$'\r' "git checkout main" "$more"
check "ctrl-r searches what is typed" "SLEEP|p|s|$ctrl_r|"$'\r' "docker ps -a" "$more"
check "ctrl-r twice takes the one before" "$first_ctrl_r|$ctrl_r|"$'\r' "docker ps -a" "$more"
check "escape leaves what was typed" "$first_ctrl_r|c|h|e|c|k|"$'\e'"|SLEEP|x" "checkx" "$more"

# Terminals like Ghostty and Rex are asked where the cursor is (CSI 6n). Keys typed
# before the terminal answers must not get lost.
check_position() {
  local name=$1 env=$2 row=$3 col=$4
  start_shell "$env"
  : > "$dump"
  local out="" chunk i
  zpty -w -n z g
  for i in {1..40}; do
    zpty -r -t z chunk 2>/dev/null && out+=$chunk
    [[ $out == *$'\e[6n'* ]] && break
    sleep 0.05
  done
  if [[ $out != *$'\e[6n'* ]]; then
    print "FAIL $name: the shell did not ask for the cursor position"
    (( failures++ ))
    return
  fi
  zpty -w -n z i
  zpty -w -n z t
  zpty -w -n z $'\e['"${row};${col}R"
  for key in " " c h; do
    sleep 0.08
    zpty -r -t z _ 2>/dev/null
    zpty -w -n z "$key"
  done
  sleep 0.4
  zpty -w -n z $'\x18\x04'
  sleep 0.3
  local got=$(<"$dump")
  if [[ "$got" != "git ch" ]]; then
    print "FAIL $name: keys typed while waiting got lost: [$got]"
    (( failures++ ))
  elif ! grep -q "^position ${row};${col} at 0 of " "${socket:h}/server.log"; then
    print "FAIL $name: the app did not get the position"
    (( failures++ ))
  else
    print "ok   $name"
  fi
}
check_position "position query keeps typed-ahead keys" "ZEST_ASK_POSITION=1" 5 3
check_position "TERM_PROGRAM=rex queries cursor position" "TERM_PROGRAM=rex" 6 4

zpty -d z 2>/dev/null
(( failures == 0 )) && print "all zsh tests passed" || print "$failures zsh test(s) failed"
exit $failures
