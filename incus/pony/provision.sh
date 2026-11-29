#!/bin/sh
set -eu

. /etc/os-release
case "$ID:$VERSION_ID" in
    alpine:3.24*)
        apk add --no-cache alpine-sdk clang clang-dev coreutils linux-headers cmake git \
            zlib-dev bash curl py3-pip gdb lldb py3-lldb libressl libressl-dev \
            openssh openssh-server-common-openrc tailscale tailscale-openrc
        adduser -D -s /bin/bash pony
        rc-update add sshd default
        rc-update add tailscale default
        ;;
    ubuntu:26.04)
        export DEBIAN_FRONTEND=noninteractive
        apt-get update
        apt-get install -y --no-install-recommends apt-transport-https build-essential \
            clang cmake git libclang-rt-dev lldb make xz-utils zlib1g-dev curl \
            python3-pip wget libssl-dev systemtap-sdt-dev ca-certificates openssh-server
        curl -fsSLo /usr/share/keyrings/tailscale-archive-keyring.gpg \
            https://pkgs.tailscale.com/stable/ubuntu/resolute.noarmor.gpg
        curl -fsSLo /etc/apt/sources.list.d/tailscale.list \
            https://pkgs.tailscale.com/stable/ubuntu/resolute.tailscale-keyring.list
        apt-get update
        apt-get install -y --no-install-recommends tailscale
        apt-get clean
        rm -rf /var/lib/apt/lists/*
        useradd --create-home --shell /bin/bash pony
        systemctl enable ssh.service tailscaled.service
        mkdir -p /etc/systemd/system/ssh.service.d
        printf '[Service]\nExecStartPre=\nExecStartPre=/usr/bin/ssh-keygen -A\nExecStartPre=/usr/sbin/sshd -t\n' \
            >/etc/systemd/system/ssh.service.d/keys.conf
        ;;
    fedora:45)
        curl -fsSLo /etc/yum.repos.d/tailscale.repo \
            https://pkgs.tailscale.com/stable/fedora/tailscale.repo
        dnf install -y clang cmake compiler-rt diffutils findutils gcc gcc-c++ \
            git libatomic libstdc++-static lldb make openssl-devel python3-lldb \
            python3-pip systemtap-sdt-devel wget which xz zlib-devel \
            openssh-server openssh-clients tailscale
        dnf clean all
        useradd --create-home --shell /bin/bash pony
        systemctl enable sshd.service tailscaled.service
        ;;
    *) echo "Unsupported release: $ID $VERSION_ID" >&2; exit 1 ;;
esac

password=$(head -c 48 /dev/urandom | base64)
printf 'pony:%s\n' "$password" | chpasswd
unset password
sed -i '1iAllowUsers pony\nPermitRootLogin no\nPasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitEmptyPasswords no' /etc/ssh/sshd_config
if command -v systemctl >/dev/null; then
    systemctl stop tailscaled.service
else
    rc-service tailscale stop || test ! -e /run/tailscale/tailscaled.sock
fi
rm -f /etc/ssh/ssh_host_* /var/lib/tailscale/tailscaled.state /var/lib/dbus/machine-id
if [ -f /etc/machine-id ]; then : >/etc/machine-id; fi
