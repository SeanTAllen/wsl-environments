# Incus development environments

## Open links in Dolly’s browser

The Arch daily and Antithesis Incus images include the browser helper. For existing containers, attach the matching Incus profiles on Dolly as described in the [Dolly setup instructions](https://github.com/SeanTAllen/nix-configurations/blob/main/hosts/x1e/README.md#open-container-links-in-brave). Then run this once in Bash on Dolly, from the root of this repository with both containers running. The files are installed directly into each container.

```bash
(
  set -e
  for guest in pony-dolly antithesis-dolly; do
    incus exec "$guest" -- sh -ec '
      if [ ! -x /usr/bin/python3 ]; then
        pacman -S --needed python
      fi'
    incus file push --create-dirs --uid 0 --gid 0 --mode 0755 \
      incus/open-host-browser "$guest/usr/local/bin/open-host-browser"
    incus file push --create-dirs --uid 0 --gid 0 --mode 0644 \
      incus/host-browser.fish "$guest/etc/fish/conf.d/host-browser.fish"
  done
)
```

Open a new fish shell as `sean` in each container to pick up `BROWSER`.

## Build a Pony development image

From the repository root on a Linux x86-64 host with Incus administration access, run one of these commands.

```bash
bash incus/pony/build-image.sh ubuntu-26.04
bash incus/pony/build-image.sh alpine-3.24
bash incus/pony/build-image.sh fedora-45
```

The builder uses the local default project. It attaches the bridge named by `INCUS_NETWORK` (default `incusbr0`) and the storage pool named by `INCUS_POOL` (default `default`). The local image aliases are `pony-dev-ubuntu-26.04`, `pony-dev-alpine-3.24`, and `pony-dev-fedora-45`. Each image includes compiler build dependencies, OpenSSH, and Tailscale. The administrator deploying the guest supplies its SSH authorized keys and enrolls it in the tailnet.

Before a rebuild, record the current fingerprint for the alias you intend to replace, for example with `incus --project default image info local:pony-dev-ubuntu-26.04`. Once a fresh guest has passed your checks, inspect that recorded fingerprint with `incus --project default image info local:FINGERPRINT`. When it has no aliases and you no longer need it for rollback, remove that image with `incus --project default image delete local:FINGERPRINT`.
