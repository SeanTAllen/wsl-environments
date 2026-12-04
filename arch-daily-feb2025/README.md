# Zulip mentions in arch-daily

The WSL and Incus image builds install the listener from GitHub Releases for the `sean` user. Interactive Fish sessions load the Claude and Codex integration. The listener connects to Zulip when the session enrolls its bot.

## Update an existing WSL environment

Run these commands as `sean` inside arch-daily WSL, from the `arch-daily-feb2025` directory of this repository.

```sh
sudo install -Dm755 setup-zulip-listener /usr/local/bin/setup-zulip-listener
sudo install -Dm644 zulip-listener.fish /etc/fish/conf.d/zulip-listener.fish
/usr/local/bin/setup-zulip-listener
```

## Update an existing Incus environment

Run these commands on Dolly, from the same directory, with `pony-dolly` running.

```sh
incus file push --create-dirs --uid 0 --gid 0 --mode 0755 setup-zulip-listener pony-dolly/usr/local/bin/setup-zulip-listener
incus file push --create-dirs --uid 0 --gid 0 --mode 0644 zulip-listener.fish pony-dolly/etc/fish/conf.d/zulip-listener.fish
incus exec pony-dolly -- setpriv --reuid=sean --regid=sean --init-groups --reset-env -- /usr/local/bin/setup-zulip-listener
```

## Start an agent

Open a new interactive Fish shell in the updated environment. Start `claude`, `codex`, or `agy` as usual. For Antigravity, install the updated [personal Zulip skill](https://github.com/SeanTAllen/claude/pull/245) in that environment. The skill starts the listener when the conversation needs a bot. Claude also loads the listener when you select a model with `--model` on startup or resume. For an existing Codex thread, use `codex resume UUID`. The native resume picker opens without the listener.
