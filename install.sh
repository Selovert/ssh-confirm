#!/bin/sh
# Install (or with --uninstall, remove) a per-user ssh-agent that can ask for
# confirmation. No sudo, and Apple's own ssh-agent is left alone.
set -eu

label=local.ssh-confirm-agent
bin="$HOME/.local/bin/ssh-confirm"
sock="$HOME/.ssh/confirm-agent.sock"
plist="$HOME/Library/LaunchAgents/$label.plist"
domain="gui/$(id -u)"

[ "$(uname)" = Darwin ] || { echo "macOS only" >&2; exit 1; }
cd "$(dirname "$0")"

unload() {
  launchctl bootout "$domain/$label" 2>/dev/null || return 0
  sleep 1 # bootout returns before the job is gone
}

if [ "${1:-}" = --uninstall ]; then
  unload
  rm -f "$plist" "$bin" "$sock"
  echo "Removed. Undo the KeePassXC override and the SSH_AUTH_SOCK line yourself."
  exit 0
fi

mkdir -p "$HOME/.local/bin" "$HOME/Library/LaunchAgents"
mkdir -p -m 700 "$HOME/.ssh"
swiftc -swift-version 5 -O ssh-confirm.swift -o "$bin"

unload
cat > "$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$label</string>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>EnvironmentVariables</key>
  <dict>
    <key>SOCK</key><string>$sock</string>
    <key>SSH_ASKPASS</key><string>$bin</string>
    <key>SSH_ASKPASS_REQUIRE</key><string>force</string>
  </dict>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/sh</string>
    <string>-c</string>
    <string>rm -f "\$SOCK"; exec /usr/bin/ssh-agent -D -a "\$SOCK"</string>
  </array>
</dict>
</plist>
PLIST
launchctl bootstrap "$domain" "$plist"

cat <<DONE
Installed. Two things left:

1. Lock the KeePassXC database, then set
   Settings > SSH Agent > SSH_AUTH_SOCK override to:
     $sock
   Then restart KeePassXC and unlock the database.
2. Add to ~/.zshrc, and open a new terminal:
     export SSH_AUTH_SOCK="\$HOME/.ssh/confirm-agent.sock"
DONE
