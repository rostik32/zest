# Regression tests for multiline command wire encoding and decoding.
# Run in an isolated interactive zsh instance.

unset ZEST_LOADED
source "$1/shell/zest.zsh" || {
  print -u2 -- "FAIL: unable to source shell/zest.zsh"
  exit 1
}

checks=0
failed=0
us=$'\x1f'

# Capture outgoing messages without contacting the app.
_zest_fd=1
_zest_write() { wire=$1 }

check_wire() {
  local sample=$1 expected=$2

  BUFFER=$sample
  CURSOR=${#BUFFER}

  _zest_line || {
    print -u2 -- "FAIL: _zest_line returned an error"
    exit 1
  }

  (( ++checks ))
  if [[ "$REPLY" != "$ZEST_SESSION$us$PWD$us$CURSOR$us$expected" ]]; then
    print -r -- "FAIL _zest_line: ${(qqqq)sample}"
    (( ++failed ))
  fi

  wire=""
  _zest_preexec "$sample" || {
    print -u2 -- "FAIL: _zest_preexec returned an error"
    exit 1
  }

  (( ++checks ))
  if [[ "$wire" != "exec$us$ZEST_SESSION$us$expected" ]]; then
    print -r -- "FAIL _zest_preexec: ${(qqqq)sample}"
    (( ++failed ))
  fi

  return 0
}

check_reply() {
  local expected=$1 encoded=$2
  local seq=$(( _zest_seq + 1 ))
  local cursor=${#expected}
  local reply_fd

  exec {reply_fd}< <(
    print -r -- "r${us}${seq}${us}set${us}${cursor}${us}${encoded}"
  ) || {
    print -u2 -- "FAIL: unable to open synthetic reply descriptor"
    exit 1
  }

  _zest_fd=$reply_fd
  _zest_buffer=""
  _zest_cursor=""

  _zest_ask tab

  (( ++checks ))
  if [[ "$REPLY" != set ||
        "$_zest_buffer" != "$expected" ||
        "$_zest_cursor" != "$cursor" ]]; then
    print -r -- "FAIL _zest_ask: ${(qqqq)expected}"
    print -r -- "  reply=${(qqqq)REPLY} cursor=$_zest_cursor buffer=${(qqqq)_zest_buffer}"
    (( ++failed ))
  fi

  exec {reply_fd}<&- || {
    print -u2 -- "FAIL: unable to close synthetic reply descriptor"
    exit 1
  }
  _zest_fd=""

  return 0
}

# Outgoing encoding.
check_wire 'git status' 'git status' || exit 1
check_wire $'first\nsecond' $'first\x1esecond' || exit 1
check_wire $'first\n\nsecond' $'first\x1e\x1esecond' || exit 1
check_wire $'first\n' $'first\x1e' || exit 1
check_wire $'echo "a\nb"' $'echo "a\x1eb"' || exit 1
check_wire $'echo \\\nhello' $'echo \\\x1ehello' || exit 1

# Incoming decoding.
check_reply 'git status' 'git status' || exit 1
check_reply $'first\nsecond' $'first\x1esecond' || exit 1
check_reply $'first\n\nsecond' $'first\x1e\x1esecond' || exit 1
check_reply $'first\n' $'first\x1e' || exit 1
check_reply $'echo "a\nb"' $'echo "a\x1eb"' || exit 1
check_reply $'echo \\\nhello' $'echo \\\x1ehello' || exit 1

# Reject incomplete test execution.
if (( checks != 18 )); then
  print -u2 -- "FAIL: expected 18 checks, executed $checks"
  exit 1
fi

print -r -- "Wire protocol: $(( checks - failed ))/$checks passed"

(( failed == 0 )) || exit 1
exit 0
