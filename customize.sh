#!/system/bin/sh

SKIPUNZIP=0

# ── abort fallback (in case the installer framework hasn't defined it) ──
if ! command -v abort >/dev/null 2>&1; then
    abort() {
        ui_print "$1" 2>/dev/null || echo "$1"
        [ -d "$MODPATH" ] && rm -rf "$MODPATH"
        exit 1
    }
fi

# ── SHA-256 helper ──
calc_sha256() {
    local file="$1"
    local line

    if command -v sha256sum >/dev/null 2>&1; then
        line="$(sha256sum "$file" 2>/dev/null)" || return 1
    elif command -v toybox >/dev/null 2>&1; then
        line="$(toybox sha256sum "$file" 2>/dev/null)" || return 1
    elif command -v busybox >/dev/null 2>&1; then
        line="$(busybox sha256sum "$file" 2>/dev/null)" || return 1
    else
        return 1
    fi

    echo "${line%% *}"
}

# ── No-BTF build: no kernel BTF fingerprint check ──
# The eBPF object is built without CO-RE relocations, so it can be loaded on
# kernels that do not provide /sys/kernel/btf/vmlinux.
ui_print "- Installing Scene Port Hider by eBPF (no kernel BTF required)"
ui_print "- Edit hideport.conf if your package or ports differ"

rm -rf "$MODPATH/service.d" "$MODPATH/hide_scene_port.sh"

# ── Permissions ──
set_permissions() {
    set_perm_recursive "$MODPATH" 0 0 0755 0644
    set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
    set_perm "$MODPATH/service.sh" 0 0 0755
    set_perm "$MODPATH/hideport_start.sh" 0 0 0755
    set_perm "$MODPATH/system/bin/hideport_loader" 0 0 0755
}
