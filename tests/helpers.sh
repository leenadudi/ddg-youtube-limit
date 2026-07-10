# Plain-shell assertion harness. Source this in each test file.
: "${FAILURES:=0}"

assert_eq() { # EXPECTED ACTUAL MSG
  if [ "$1" = "$2" ]; then
    echo "ok   - $3"
  else
    echo "FAIL - $3: expected [$1] got [$2]"
    FAILURES=$((FAILURES + 1))
  fi
}

assert_ok() { # MSG CMD...
  local msg="$1"; shift
  if "$@"; then echo "ok   - $msg"; else echo "FAIL - $msg (command failed: $*)"; FAILURES=$((FAILURES + 1)); fi
}

assert_fail() { # MSG CMD...
  local msg="$1"; shift
  if "$@"; then echo "FAIL - $msg (command unexpectedly succeeded: $*)"; FAILURES=$((FAILURES + 1)); else echo "ok   - $msg"; fi
}

finish() {
  if [ "$FAILURES" -ne 0 ]; then
    echo "== $FAILURES assertion(s) FAILED =="
    exit 1
  fi
  echo "== all assertions passed =="
}
