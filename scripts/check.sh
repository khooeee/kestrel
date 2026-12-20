#!/bin/sh
# Builds the app without signing and runs KestrelCore's unit tests.
# It never launches the app.
#
#   scripts/check.sh
#
# It also generates the gitignored Xcode project when it is missing or stale.
set -u
cd "$(git rev-parse --show-toplevel)" || exit 1
PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
logs=$(mktemp -d "${TMPDIR:-/tmp}/kestrel-check.XXXXXX")

# Runs one step quietly. On failure, prints the error lines and keeps the full log.
step() {
  name=$1
  shift
  log="$logs/$(echo "$name" | tr ' ' '-').log"
  started=$(date +%s)
  if "$@" >"$log" 2>&1; then
    echo "ok    $name ($(($(date +%s) - started))s)"
  else
    echo "FAIL  $name, full log: $log"
    grep -E "error|failed|FAILED|✘" "$log" | head -30 | grep . || tail -20 "$log"
    exit 1
  fi
}

generateProject() {
  [ -d Kestrel.xcodeproj ] && [ ! project.yml -nt Kestrel.xcodeproj ] && return 0
  xcodegen generate --quiet
}

buildApp() {
  generateProject && xcodebuild -project Kestrel.xcodeproj -scheme Kestrel -configuration Debug \
    -destination 'platform=macOS' -derivedDataPath build/DerivedData-check \
    CODE_SIGNING_ALLOWED=NO -quiet build
}

testCore() {
  swift test --package-path Packages/KestrelCore
}

step "core tests" testCore
step "app build" buildApp
rm -rf "$logs"
