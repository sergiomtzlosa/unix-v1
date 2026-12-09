#!/usr/bin/env bash
#
# build-mac.sh - macOS build helper for the 1st Edition UNIX restoration.
#
# This script is a thin wrapper around the repo's Makefiles. Run it with no
# arguments to see the available commands.
#
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

SCRIPT_NAME="$(basename "$0")"

if [[ -t 1 ]]; then
    BOLD=$'\033[1m'
    RED=$'\033[31m'
    GREEN=$'\033[32m'
    YELLOW=$'\033[33m'
    BLUE=$'\033[34m'
    RESET=$'\033[0m'
else
    BOLD=''
    RED=''
    GREEN=''
    YELLOW=''
    BLUE=''
    RESET=''
fi

info() {
    printf '%s==>%s %s\n' "$BLUE" "$RESET" "$*"
}

success() {
    printf '%sOK:%s %s\n' "$GREEN" "$RESET" "$*"
}

warn() {
    printf '%sWarning:%s %s\n' "$YELLOW" "$RESET" "$*" >&2
}

error() {
    printf '%sError:%s %s\n' "$RED" "$RESET" "$*" >&2
}

die() {
    error "$*"
    exit 1
}

show_help() {
    cat <<EOF
${BOLD}Usage:${RESET} ./${SCRIPT_NAME} <command>

macOS build helper for the 1st Edition UNIX restoration.

${BOLD}Commands:${RESET}
  build       Build the host tools, kernel, and bootable disk images
  clean       Remove build output and disk images (keeps compiled tools)
  rebuild     Run 'clean' followed by 'build'
  distclean   Remove build output, images, and compiled tools
  run         Build if necessary, then start UNIX in the SIMH simulator
  help        Show this help and exit

Run './${SCRIPT_NAME}' with no arguments to show this help.

${BOLD}Output:${RESET}
  images/     rf0.dsk, rk0.dsk, and m792low.load
  build/      Intermediate kernel sources and filesystem trees
  tools/      Compiled host tools (pdp11, mkfs, ml, apout)

${BOLD}Examples:${RESET}
  ./${SCRIPT_NAME} build
  ./${SCRIPT_NAME} clean
  ./${SCRIPT_NAME} rebuild
  ./${SCRIPT_NAME} run

EOF
}

require_macos() {
    if [[ "$(uname -s)" != "Darwin" ]]; then
        warn "This helper is intended for macOS; detected $(uname -s). Continuing anyway."
    fi
}

require_tools() {
    local missing=()
    local tool

    for tool in "$@"; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            missing+=("$tool")
        fi
    done

    if [[ ${#missing[@]} -gt 0 ]]; then
        error "Missing required command(s): ${missing[*]}"
        cat >&2 <<EOF

Install the Xcode Command Line Tools, which provide make, cc, git,
python3, and patch:

  xcode-select --install

If python3 is still unavailable afterwards, install it with Homebrew:

  brew install python

EOF
        exit 1
    fi
}

check_environment() {
    require_macos

    if [[ "$(uname -s)" == "Darwin" ]] && ! xcode-select -p >/dev/null 2>&1; then
        die "Xcode Command Line Tools not found. Install them with: xcode-select --install"
    fi

    require_tools make cc git python3 patch
}

ensure_simh_submodule() {
    if [[ -f tools/simh/makefile ]]; then
        return
    fi

    info "Initializing the SIMH submodule (first build only)..."
    if ! git submodule update --init --recursive; then
        die "Could not initialize tools/simh. Check your network connection and run 'git submodule update --init --recursive' manually."
    fi

    if [[ ! -f tools/simh/makefile ]]; then
        die "tools/simh is still empty after initializing the submodule."
    fi
}

clean_build() {
    info "Removing build artifacts and disk images..."
    make -C build clean
}

build_all() {
    ensure_simh_submodule

    info "Building host tools (pdp11, mkfs, ml, apout)..."
    make -C tools

    info "Building the kernel and disk images..."
    make -C build install

    success "Build complete."
    printf 'Disk images are in %s/images\n' "$ROOT_DIR"
    printf 'To boot UNIX, run: ./%s run\n' "$SCRIPT_NAME"
}

cmd_build() {
    check_environment
    build_all
}

cmd_clean() {
    require_tools make
    clean_build
    success "Clean complete. Compiled tools in tools/ were kept."
}

cmd_rebuild() {
    check_environment
    clean_build
    build_all
}

cmd_distclean() {
    require_tools make

    info "Removing build output, disk images, and compiled tools..."
    make -C build distclean

    if [[ -f tools/simh/makefile ]]; then
        make -C tools clean
    else
        rm -f tools/pdp11 tools/mkfs tools/ml
        make -C tools/apout clean
    fi

    success "Distclean complete. The SIMH source checkout was kept."
}

cmd_run() {
    check_environment
    ensure_simh_submodule

    info "Starting 1st Edition UNIX in SIMH..."
    printf 'Log in as root. To quit, press Ctrl-E and then q.\n\n'
    make run
}

main() {
    if [[ $# -eq 0 ]]; then
        show_help
        exit 0
    fi

    if [[ $# -gt 1 ]]; then
        die "Too many arguments. Run './${SCRIPT_NAME} help' for usage."
    fi

    case "$1" in
        build)
            cmd_build
            ;;
        clean)
            cmd_clean
            ;;
        rebuild)
            cmd_rebuild
            ;;
        distclean)
            cmd_distclean
            ;;
        run)
            cmd_run
            ;;
        help|-h|--help)
            show_help
            ;;
        *)
            error "Unknown command: $1"
            printf '\n'
            show_help
            exit 1
            ;;
    esac
}

main "$@"
