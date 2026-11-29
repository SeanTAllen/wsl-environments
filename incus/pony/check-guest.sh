#!/bin/sh
set -eu
. /etc/os-release
case "$1:$ID:$VERSION_ID" in
    ubuntu-26.04:ubuntu:26.04|alpine-3.24:alpine:3.24*|fedora-45:fedora:45) ;;
    *) echo "Unexpected guest: $ID $VERSION_ID" >&2; exit 1 ;;
esac
test "$(id -u pony)" -ne 0
test -c /dev/net/tun
for tool in clang clang++ git cmake lldb python3 make ssh; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
for _ in $(seq 1 60); do
    if test -s /etc/ssh/ssh_host_ed25519_key.pub && test -S /run/tailscale/tailscaled.sock; then break; fi
    sleep 1
done
/usr/sbin/sshd -T | grep -ix 'passwordauthentication no'
expected=$(cut -d ' ' -f 2 /etc/ssh/ssh_host_ed25519_key.pub)
test -n "$expected"
for _ in $(seq 1 30); do
    served=$(ssh-keyscan -T 2 -t ed25519 127.0.0.1 2>/dev/null | cut -d ' ' -f 3)
    if [ -n "$expected" ] && [ "$served" = "$expected" ]; then break; fi
    sleep 1
done
test "$served" = "$expected"
tailscale status --json | python3 -c 'import json,sys; assert json.load(sys.stdin)["BackendState"] == "NeedsLogin"'
