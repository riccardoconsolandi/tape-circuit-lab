# Sourced by the launch scripts. Sets $python to a Python 3.13 without naming any machine.
# Order: TAPE_PYTHON, an untracked .python-path file, the project environment, usual locations.
tape_find_python() {
  local base="$1" saved="" candidate
  [[ -r "$base/.python-path" ]] && read -r saved < "$base/.python-path" || true
  for candidate in "${TAPE_PYTHON:-}" "$saved" "$base/backend/.venv/bin/python" \
      /opt/homebrew/bin/python3.13 /usr/local/bin/python3.13 \
      /Library/Frameworks/Python.framework/Versions/3.13/bin/python3.13 \
      "$(command -v python3.13 || true)" "$(command -v python3 || true)"; do
    [[ -n "$candidate" && -x "$candidate" ]] || continue
    if "$candidate" -I -c 'import sys; sys.exit(sys.version_info[:2] != (3, 13))' 2>/dev/null; then
      python="$candidate"
      return 0
    fi
  done
  print -u2 'Python 3.13 was not found. Set TAPE_PYTHON to its path.'
  return 1
}
