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
# The runtime and its SDK children must be insulated from host Python settings.
for name in ${(k)parameters}; do
  [[ "$name" != PYTHON* ]] || unset "$name"
done
export PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1
python_home="$runtime/Python.framework/Versions/3.13"
python="$python_home/bin/python3.13"
if [[ -x "$python" ]]; then
  export PYTHONHOME="$python_home"
  export PYTHONPATH=""
else
  export PATH="/opt/homebrew/bin:/usr/bin:/bin:$PATH"
  export PYTHONPATH="$runtime/backend/.local-packages:$runtime/backend/.venv/lib/python3.13/site-packages:$runtime/backend/.packages"
  source "$runtime/scripts/python.sh"
  tape_find_python "$default_state"
fi
ngspice="$runtime/ngspice/bin/ngspice"
if [[ -x "$ngspice" && -z "${TAPE_NGSPICE:-}" ]]; then
  export TAPE_NGSPICE="$ngspice"
  export SPICE_LIB_DIR="$runtime/ngspice/share/ngspice"
  export SPICE_SCRIPTS="$SPICE_LIB_DIR/scripts"
fi
case "${1:-}" in
  --check-rc) exec "$python" -P scripts/check_rc.py ;;
  --mcp) exec "$python" scripts/mcp.py ;;
  --headless|--app|"") exec "$python" scripts/start.py "$@" ;;
  *) print -u2 'Usage: Start.command [--headless|--app|--mcp|--check-rc]'; exit 2 ;;
esac
