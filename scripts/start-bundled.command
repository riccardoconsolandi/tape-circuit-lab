#!/bin/zsh
set -eu
cd "${0:A:h}"
runtime="$PWD"
# Runtime is nested under Contents/Resources in the signed app.
checkout="${runtime:h:h:h:h}"
if [[ -f "$checkout/Start.command" && -d "$checkout/backend/app" ]]; then
  default_state="$checkout"
else
  default_state="$HOME/Library/Application Support/TAPE Circuit Lab"
fi
export TAPE_SESSION_ROOT="${TAPE_SESSION_ROOT:-$default_state}"
export TAPE_EDITOR_BUNDLE="${runtime:h}/Editor.app"
export PATH="/opt/homebrew/bin:/usr/bin:/bin:$PATH"
export PYTHONPATH="$runtime/backend/.local-packages:$runtime/backend/.venv/lib/python3.13/site-packages:$runtime/backend/.packages"
export PYTHONDONTWRITEBYTECODE=1
source "$runtime/scripts/python.sh"
tape_find_python "$default_state"
case "${1:-}" in
  --check-rc) exec "$python" -P scripts/check_rc.py ;;
  --mcp) exec "$python" scripts/mcp.py ;;
  --headless|--app|"") exec "$python" scripts/start.py "$@" ;;
  *) print -u2 'Usage: Start.command [--headless|--app|--mcp|--check-rc]'; exit 2 ;;
esac
