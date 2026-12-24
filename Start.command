#!/bin/zsh
set -eu
cd "${0:A:h}"
export PATH=$HOME/development/flutter/bin:$PATH
export PATH="/opt/homebrew/bin:$PATH"
export PYTHONPATH="$PWD/backend/.local-packages:$PWD/backend/.venv/lib/python3.13/site-packages"
export PYTHONDONTWRITEBYTECODE=1
source scripts/python.sh
tape_find_python "$PWD"
PY="$python"
case "${1:-}" in
  --environment) exec "$PY" -P scripts/environment.py ;;
  --live-check) cd backend; exec "$PY" -P ../scripts/live_check.py --isolated ;;
  --check-rc) exec "$PY" -P scripts/check_rc.py ;;
  --mcp) exec "$PY" scripts/mcp.py ;;
  --test) cd backend; exec "$PY" -m pytest -q ;;
  --headless|--app|"") exec "$PY" scripts/start.py "$@" ;;
  *) echo 'Usage: ./Start.command [--headless|--app|--check-rc|--live-check|--environment|--mcp|--test]' >&2; exit 2 ;;
esac
