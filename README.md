# ssh-confirm

Touch ID prompts for **individual** SSH keys on macOS, with keys kept in KeePassXC.

KeePassXC has a per-key "Require user confirmation when this key is used" option,
but macOS ships no `ssh-askpass`, so the agent refuses those keys without asking.
Since macOS 14.6, `launchctl setenv SSH_ASKPASS` reportedly no longer reaches
Apple's agent either ([details](https://github.com/theseal/ssh-askpass/issues/54)).

This runs a second copy of the stock `/usr/bin/ssh-agent`, with a small Touch ID
helper set in its own LaunchAgent.

## New Mac

Needs the Xcode command line tools (`xcode-select --install`).

1. Run `./install.sh`
2. Lock the database first, so no unconfirmed copies of the keys stay in Apple's
   agent. In KeePassXC > Settings > SSH Agent, set the **SSH_AUTH_SOCK override** to
   the path the script prints. Then restart KeePassXC and unlock the database.
3. Add to `~/.zshrc`: `export SSH_AUTH_SOCK="$HOME/.ssh/confirm-agent.sock"`

If GUI apps need the keys too, put this at the top of `~/.ssh/config`:

    Host *
      IdentityAgent ~/.ssh/confirm-agent.sock

The per-key checkbox is saved in the KeePassXC entry, so it moves with the database.

## Test

    ssh-add -T =(ssh-add -L | grep NAME) && echo SIGN_OK

Approving prints `SIGN_OK`. Cancelling must fail.

Apple's agent should not hold any of these keys, because it would use them without
asking:

    SSH_AUTH_SOCK=$(launchctl getenv SSH_AUTH_SOCK) ssh-add -l

If it lists any, clear them with the same command and `-D` instead of `-l`.

## Good to know

- After changing a key's checkbox, lock and unlock the database. The setting is
  only applied when a key is added to the agent.
- An unanswered prompt is refused after 30 seconds. The agent handles one request
  at a time, so other SSH logins wait until then.
- If the agent restarts it has no keys: lock and unlock the database.

Remove everything with `./install.sh --uninstall`.
