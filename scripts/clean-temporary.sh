#!/bin/zsh
# Removes only caches that the tests and the tools write again on their next run.
# Without --yes it lists what it would remove. It never enters a runtime folder
# (.venv, .local-packages, .flutter, .wheels) or any folder that holds projects,
# exports or evidence.
set -eu
cd "${0:A:h}/.."

case "${1:-}" in
  ""|--yes) ;;
  *) print -u2 'Usage: scripts/clean-temporary.sh [--yes]'; exit 2 ;;
esac

found=()
for base in backend/app backend/tests scripts; do
  while IFS= read -r folder; do
    found+=("$folder")
  done < <(find "$base" -type d -name __pycache__ -prune)
done
for folder in backend/.pytest_cache .pytest_cache; do
  [[ -d "$folder" ]] && found+=("$folder")
done

if (( ${#found} == 0 )); then
  print 'Nothing to clean.'
  exit 0
fi
print -l -- "${found[@]}"
if [[ "${1:-}" != --yes ]]; then
  print "${#found} cache folders. Run again with --yes to remove them."
  exit 0
fi
rm -rf -- "${found[@]}"
print "Removed ${#found} cache folders."
