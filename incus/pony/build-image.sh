#!/usr/bin/env bash
set -euo pipefail
case "${1-}" in
    alpine-3.24) base=alpine/3.24 ;;
    ubuntu-26.04) base=ubuntu/26.04 ;;
    fedora-45) base=fedora/45 ;;
    *) echo "Usage: $0 {ubuntu-26.04|alpine-3.24|fedora-45}" >&2; exit 2 ;;
esac
[[ $# == 1 ]]
scripts=$(cd "$(dirname "$0")" && pwd)
alias="pony-dev-$1"
token=$(cat /proc/sys/kernel/random/uuid)
builder="pony-build-$token"
candidate="pony-candidate-$token"
instances=()
publishing=false
promotion_attempted=false
incus() { command incus --project default "$@"; }
cleanup() {
    local status=$1 stable owner staged instance
    for name in "${instances[@]}"; do
        if ! instance=$(incus list local: "^${name}$" -c n -f csv); then
            status=1
        elif [[ "$instance" == "$name" ]]; then
            if owner=$(incus config get "local:$name" user.pony-image-build) && [[ "$owner" == "$token" ]]; then
                incus delete --force "local:$name" || status=1
            else
                echo "Could not verify ownership of $name; keeping it" >&2
                status=1
            fi
        fi
    done
    if "$publishing"; then
        if ! staged=$(incus image list local: "$candidate" -c F -f csv); then
            status=1
        elif [[ -z "$staged" ]]; then
            :
        elif "$promotion_attempted"; then
            incus image alias delete "local:$candidate" || status=1
        elif ! stable=$(incus image list local: "$alias" -c F -f csv); then
            echo "Could not determine whether $candidate is in use; keeping it" >&2
            status=1
        elif grep -Fxq "$staged" <<< "$stable"; then
            incus image alias delete "local:$candidate" || status=1
        else
            incus image delete "local:$candidate" || status=1
        fi
    fi
    exit "$status"
}
trap 'cleanup "$?"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

create_instance() {
    instances+=("$2")
    incus init "$1" "local:$2" --no-profiles --network "${INCUS_NETWORK:-incusbr0}" \
        --storage "${INCUS_POOL:-default}" --device eth0,security.port_isolation=true \
        -c security.privileged=false -c "user.pony-image-build=$token"
    incus start "local:$2"
}
create_instance "images:$base" "$builder"
incus exec "local:$builder" --mode non-interactive -- sh -es <<'WAIT_FOR_NETWORK'
for _ in $(seq 1 90); do
    if ip route | grep -q "^default "; then exit 0; fi
    sleep 1
done
exit 1
WAIT_FOR_NETWORK
incus exec "local:$builder" --mode non-interactive -- sh -s <"$scripts/provision.sh"
incus stop "local:$builder"
publishing=true
incus publish "local:$builder" local: --alias "$candidate" --compression gzip "pony.build-id=$token"
fingerprint=$(incus image list local: "$candidate" -c F -f csv)
[[ "$fingerprint" =~ ^[0-9a-f]{64}$ ]]
keys=()
for n in 1 2; do
    name="pony-check-$n-$token"
    create_instance "local:$fingerprint" "$name"
    incus exec "local:$name" --mode non-interactive -- sh -s -- "$1" <"$scripts/check-guest.sh"
    keys+=("$(incus exec "local:$name" -- cut -d ' ' -f 2 /etc/ssh/ssh_host_ed25519_key.pub)")
done
[[ -n "${keys[0]}" && -n "${keys[1]}" && "${keys[0]}" != "${keys[1]}" ]]

promotion_attempted=true
if incus query "local:/1.0/images/aliases/$alias" >/dev/null 2>&1; then
    incus query -X PUT "local:/1.0/images/aliases/$alias" -d "{\"target\":\"$fingerprint\"}"
else
    incus image alias create "local:$alias" "$fingerprint"
fi
printf '%s %s\n' "$alias" "$fingerprint"
