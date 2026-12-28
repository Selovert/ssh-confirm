# ssh-confirm

Touch ID prompts for **individual** SSH keys on macOS, with keys kept in KeePassXC.

KeePassXC has a per-key "Require user confirmation when this key is used" option,
but macOS ships no `ssh-askpass`, so the agent refuses those keys without asking.
Since macOS 14.6, `launchctl setenv SSH_ASKPASS` reportedly no longer reaches
Apple's agent either ([details](https://github.com/theseal/ssh-askpass/issues/54)).

This runs a second copy of the stock `/usr/bin/ssh-agent` as a Homebrew service, with
a small Touch ID helper.

## Install

    brew install selovert/tap/ssh-confirm
    brew services start ssh-confirm

It compiles on your Mac, so it needs the Xcode command line tools
(`xcode-select --install`). Don't use `sudo` with `brew services`: the agent has to
run as you.

Then point KeePassXC and your shell at the new agent.

### KeePassXC

1. Get the full path of the socket. KeePassXC needs it written out, without `~` or
   `$HOME`:

       echo "$HOME/.ssh/confirm-agent.sock"

2. **Lock the database.** Otherwise unconfirmed copies of the keys can stay in Apple's
   agent, which signs without asking.
3. In Settings > SSH Agent, turn on the SSH Agent integration and paste the path into
   **SSH_AUTH_SOCK override**.
4. Restart KeePassXC and unlock the database.
5. For each key that should ask, open its entry, go to SSH Agent, and turn on
   **Require user confirmation when this key is used**. Then lock and unlock the
   database, because the setting only applies when a key is added to the agent.

The checkbox is saved in the entry, so it moves with the database to your other Macs.
The override is set on each Mac.

### Shell

Add this line to `~/.zshrc`, then open a new terminal:

    export SSH_AUTH_SOCK="$HOME/.ssh/confirm-agent.sock"

If `~/.zshrc` already sets `SSH_AUTH_SOCK` for another agent, replace that line.

### GUI apps

Apps that don't read `~/.zshrc` still use Apple's agent. If they need the keys and use
the system `ssh`, put this at the top of `~/.ssh/config`:

    Host *
      IdentityAgent ~/.ssh/confirm-agent.sock

## Test

`ssh-add -l` should list your keys. Then, with part of a key's name for NAME:

    ssh-add -T =(ssh-add -L | grep NAME) && echo SIGN_OK

Approving prints `SIGN_OK`. Cancelling must fail.

Apple's agent should not hold any of these keys, because it would use them without
asking:

    SSH_AUTH_SOCK=$(launchctl getenv SSH_AUTH_SOCK) ssh-add -l

If it lists any, clear them with the same command and `-D` instead of `-l`.

## Good to know

- If the agent restarts it has no keys: lock and unlock the database.
- An unanswered prompt is refused after 30 seconds. The agent handles one request
  at a time, so other SSH logins wait until then.

## Uninstall

1. Lock the database, clear the SSH_AUTH_SOCK override in KeePassXC, and restart it.
2. Turn off "Require user confirmation" on your keys. Without the helper, Apple's
   agent refuses them.
3. Remove the lines you added to `~/.zshrc` and `~/.ssh/config`.
4. Run:

       brew services stop ssh-confirm
       brew uninstall ssh-confirm
