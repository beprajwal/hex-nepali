#!/usr/bin/env bash
# Build the language pill, start it now, and start it at every login.
#
#   ./menubar/install.sh              install or update
#   ./menubar/install.sh --uninstall  stop it and remove everything this installed
#
# Needs the Xcode Command Line Tools (xcode-select --install).
set -euo pipefail

label=io.github.beprajwal.hex-language
folder="$HOME/Library/Application Support/hex-nepali"
plist="$HOME/Library/LaunchAgents/$label.plist"
domain="gui/$(id -u)"

stop() {
  launchctl bootout "$domain/$label" 2>/dev/null || true
  # bootout returns before the job is gone, and starting it again too soon fails.
  for _ in $(seq 50); do
    launchctl print "$domain/$label" >/dev/null 2>&1 || return 0
    sleep 0.1
  done
}

case ${1:-} in
  "") ;;
  --uninstall)
    stop
    rm -f "$plist" "$folder/HexLanguage"
    defaults delete HexLanguage 2>/dev/null || true # where an older version was dragged to
    rmdir "$folder" 2>/dev/null || true
    echo "Removed the language pill."
    exit 0
    ;;
  *)
    echo "Usage: $0 [--uninstall]" >&2
    exit 2
    ;;
esac

mkdir -p "$folder" "$(dirname "$plist")"
swiftc -O "$(dirname "$0")/HexLanguage.swift" -o "$folder/HexLanguage.new"
stop
mv "$folder/HexLanguage.new" "$folder/HexLanguage"

cat > "$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key><array><string>$folder/HexLanguage</string></array>
  <key>RunAtLoad</key><true/>
  <key>ProcessType</key><string>Interactive</string>
</dict>
</plist>
PLIST
launchctl bootstrap "$domain" "$plist"
echo "The language pill is running. It will start again when you log in."
