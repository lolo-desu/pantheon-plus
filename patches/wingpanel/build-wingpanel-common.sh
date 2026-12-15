#!/usr/bin/env bash
# Shared fetch, Mutter-51 patch, and Meson build helpers for Wingpanel patch scripts.
# Sourced by build-wingpanel-patched.sh and build-wingpanel-interface-patched.sh.

if [[ "${_PANTHEON_WINGPANEL_COMMON_LOADED:-0}" -eq 1 ]]; then
    return 0
fi
_PANTHEON_WINGPANEL_COMMON_LOADED=1

wingpanel_parse_common_args() {
    WINGPANEL_BUILD_TAG="${UPSTREAM_TAG:-${WINGPANEL_TAG:-}}"
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --version)
                if [[ $# -lt 2 ]]; then
                    echo "Error: --version requires a tag argument" >&2
                    exit 2
                fi
                WINGPANEL_BUILD_TAG="$2"
                shift 2
                ;;
            -h|--help)
                echo "Usage: $(basename "$0") [--version TAG]"
                echo "Env overrides: UPSTREAM_TAG or WINGPANEL_TAG (defaults to installed wingpanel version, fallback 8.0.4)"
                exit 0
                ;;
            *)
                echo "Unknown option: $1" >&2
                exit 2
                ;;
        esac
    done
}

wingpanel_resolve_tag() {
    if [[ -z "${WINGPANEL_BUILD_TAG:-}" ]]; then
        WINGPANEL_BUILD_TAG="$(detect_installed_pkg_version wingpanel wingpanel libwingpanel-9-0 libwingpanel-2.0-0 || true)"
        WINGPANEL_BUILD_TAG="${WINGPANEL_BUILD_TAG:-8.0.4}"
    fi
}

wingpanel_fetch_and_prepare_source() {
    local workdir="$1"
    local tag="$2"

    git clone --filter=blob:none https://github.com/elementary/wingpanel.git "$workdir/src"
    git -C "$workdir/src" checkout "$tag"

    if is_mutter_51_plus; then
        echo "==> Detected Mutter ${MUTTER_API} (>= 51); applying Arch GTK4 + Mutter-51 patches..."
        git clone --depth 1 https://gitlab.archlinux.org/archlinux/packaging/packages/wingpanel.git "$workdir/arch"
        git -C "$workdir/src" cherry-pick -n \
            cd4852e3a28fa5b14dc2ea88810a4754d7e1d226 \
            1958f5d586bc947212c8822e47f22492d41e56d3 \
            8bc5eeb8f97c436494f744211046992d83a5e0b4 \
            8926c60ac819b12b45cca52ee59b63f7158ee403 || true
        if [[ -f "$workdir/arch/wingpanel-mutter51.patch" ]]; then
            git -C "$workdir/src" apply -3 "$workdir/arch/wingpanel-mutter51.patch"
        fi
    else
        echo "==> Detected Mutter ${MUTTER_API:-<51} (Debian/Ubuntu/elementary); building directly against system Wingpanel/Mutter."
    fi
}

wingpanel_meson_build_and_stage() {
    local workdir="$1"
    shift

    meson setup "$workdir/build" "$workdir/src" \
        --prefix=/usr \
        --libdir="${MESON_LIBDIR}" \
        --libexecdir="${MESON_LIBDIR}" \
        --sbindir=bin \
        --buildtype=release \
        --auto-features=enabled \
        "$@"

    meson compile -C "$workdir/build"
    meson install -C "$workdir/build" --destdir "$workdir/destdir"
}
