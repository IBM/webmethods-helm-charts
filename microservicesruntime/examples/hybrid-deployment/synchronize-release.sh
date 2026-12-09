#!/bin/bash
# Runs only before MSR starts. The approved repository must be immutable per release.
set -Eeuo pipefail
umask 0002
: "${HOST_DIR:?}" "${SERVICE_NAME:?}" "${RELEASE_ROOT:?}"
valid_id() { [[ $1 =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]]; }
valid_id "$SERVICE_NAME" || exit 1
state="$HOST_DIR/hybrid-state"
live="$HOST_DIR/$SERVICE_NAME"
stage="$HOST_DIR/.hybrid-stage"
backup="$HOST_DIR/.hybrid-backup"
mkdir -p "$state"
log() { printf '[%s] %s\n' "${POD_NAME:-local}" "$*"; }
die() { log "ERROR: $*" >&2; exit 1; }
write_marker() { printf '%s\n' "$2" > "$state/.$1.tmp"; mv -f "$state/.$1.tmp" "$state/$1"; }
finish_sync() {
  # Only bootstrap is automatically activated. Never clear operator markers.
  if [[ -e "$state/bootstrap" && ! -e "$state/maintenance" && ! -e "$state/in-progress" ]]; then
    touch "$state/active"
  fi
  rm -rf -- "$backup"
  rm -f -- "$state/bootstrap" "$state/sync-target"
  log "Release $desired synchronized"
}
# A Deployer transaction takes precedence. Start MSR for recovery, but keep it unready.
if [[ -e "$state/in-progress" ]]; then
  [[ ! -e "$state/sync-target" && -d "$live/packages" && -d "$live/config" ]] || die 'Conflicting or incomplete deployment state'
  log 'Deployer transaction pending; preserving local assets'
  exit 0
fi
# Maintenance is an operator lock, not permission to overwrite local changes.
if [[ -e "$state/maintenance" && ! -e "$state/sync-target" ]]; then
  [[ -d "$live/packages" && -d "$live/config" ]] || die 'Maintenance replica has no usable assets'
  log 'Maintenance lock present; preserving local assets'
  exit 0
fi
current=$(cat "$state/current-release" 2>/dev/null || true)
if [[ -f "$state/sync-target" ]]; then
  desired=$(cat "$state/sync-target")
else
  desired=$(cat "$RELEASE_ROOT/current")
fi
valid_id "$desired" || die 'Invalid approved release ID'
if [[ "$current" == "$desired" && ! -e "$state/sync-target" ]]; then
  [[ -d "$live/packages" && -d "$live/config" ]] || die 'Recorded release is missing assets'
  log "Release $desired already installed; no files copied"
  exit 0
fi
# The release marker is written only after the live directory has been installed.
# If cleanup was interrupted, do not rebuild from a partially removed backup.
if [[ "$current" == "$desired" && -e "$state/sync-target" ]]; then
  [[ -d "$live/packages" && -d "$live/config" ]] || die 'Committed release missing assets'
  finish_sync
  exit 0
fi
source_dir="$RELEASE_ROOT/releases/$desired"
[[ -f "$source_dir/READY" && -d "$source_dir/packages" && -d "$source_dir/config" ]] || die "Release $desired incomplete"
# Do not adopt a populated PVC without an explicit release record.
if [[ -z "$current" && ! -e "$state/sync-target" && -d "$live" ]]; then
  [[ -z $(ls -A "$live") ]] || die 'Untracked existing assets; adopt explicitly before synchronization'
fi
# Persist intent before changing any live files. Retry uses the same immutable release.
if [[ ! -e "$state/sync-target" ]]; then
  [[ ! -e "$backup" ]] || die 'Unexpected backup directory'
  if [[ -z "$current" && ! -e "$state/active" ]]; then
    touch "$state/bootstrap"
  fi
  write_marker sync-target "$desired"
fi
log "Synchronizing release $desired"
rm -rf -- "$stage"
mkdir -p "$stage"
# Preserve unrelated service-directory data; replace only packages and config.
if [[ -d "$backup" ]]; then
  cp -a --no-preserve=ownership "$backup/." "$stage/"
elif [[ -d "$live" ]]; then
  cp -a --no-preserve=ownership "$live/." "$stage/"
fi
rm -rf -- "$stage/packages" "$stage/config"
cp -a --no-preserve=ownership "$source_dir/packages" "$source_dir/config" "$stage/"
# Both renames are on the replica PVC. MSR cannot start until this script succeeds.
if [[ -e "$live" ]]; then
  if [[ ! -e "$backup" ]]; then mv -T "$live" "$backup"; else rm -rf -- "$live"; fi
fi
mv -T "$stage" "$live"
write_marker current-release "$desired"
finish_sync
