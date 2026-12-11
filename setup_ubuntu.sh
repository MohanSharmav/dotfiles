#!/usr/bin/env bash
# Ubuntu (and Debian-family) setup for these dotfiles. Safe to re-run.
# Works without sudo: apt packages are the only step that needs it, and every
# tool after that installs under $HOME.
#
#   1. apt packages (build tools, zsh, python3-pip; clipboard tools and fonts on
#      a desktop). Skipped with a warning when there is no sudo.
#   2. zsh: built under ~/.local when apt couldn't install it
#   3. Config links (backing up whatever was there) incl. Linux-only configs
#   4. User-space tools: rustup, uv, bun, mise + its tools, pixi extras (tig,
#      chafa, poppler, ...), Oh My Zsh, zsh plugins, Rust tools, Neovim
#      plugins, tmux plugins, terminfo, Claude Code
#   5. Desktop only: JetBrainsMono Nerd Font in ~/.local/share/fonts
#   6. zsh as the login shell (chsh, or exec zsh from ~/.bashrc without it)
#   7. Verification
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_TAG="setup_ubuntu"
DRY_RUN=0
SKIP_NETWORK=0
NO_APT=0
NO_CHSH=0
MODE=auto # desktop | server | auto (desktop when a display session is present)
PRINT_LINKS=0

usage() {
	cat <<'EOF'
Usage: ./setup_ubuntu.sh [options]

Sets up these dotfiles on Ubuntu/Debian: apt packages, config links (existing
files are backed up to ~/.dotfiles_backup_<time>), user-space tools under
$HOME, Neovim and tmux plugins, Rust tools, terminfo, Claude Code, and zsh as
the login shell. Safe to re-run.

Options:
  --desktop        Treat as a desktop: clipboard tools + Nerd Font (default when
                   $DISPLAY, $WAYLAND_DISPLAY or $XDG_CURRENT_DESKTOP is set)
  --server         Treat as a headless server: no fonts or clipboard tools
                   (copying works over OSC 52 from tmux/nvim)
  --no-apt         Don't use apt/sudo at all (zsh is then built under ~/.local)
  --no-chsh        Don't change the login shell
  --skip-network   Offline: only relink configs and verify (used by update.sh)
  --dry-run        Print every change instead of making it
  -h, --help       Show this help

Updating later: ./update.sh
EOF
}

while [[ $# -gt 0 ]]; do
	case "$1" in
	--desktop) MODE=desktop ;;
	--server) MODE=server ;;
	--no-apt) NO_APT=1 ;;
	--no-chsh) NO_CHSH=1 ;;
	--skip-network) SKIP_NETWORK=1 ;;
	--dry-run) DRY_RUN=1 ;;
	--print-links) PRINT_LINKS=1 ;; # for tests/test_setup_scripts.py
	-h | --help)
		usage
		exit 0
		;;
	*)
		echo "Unknown option: $1" >&2
		usage >&2
		exit 2
		;;
	esac
	shift
done

# shellcheck source=scripts/setup-common.sh
source "$DOTFILES_DIR/scripts/setup-common.sh"

# Configs only Linux uses (keep in sync with mise.toml [dotfiles], os = "linux").
LINUX_LINKS=(
	"autokey/data:$HOME/.config/autokey/data"
)

if [[ $PRINT_LINKS -eq 1 ]]; then
	print_links "${COMMON_LINKS[@]}" "${LINUX_LINKS[@]}"
	exit 0
fi

if [[ "$(uname -s)" != "Linux" ]]; then
	echo "setup_ubuntu.sh is for Ubuntu/Debian; on macOS run ./setup_mac.sh" >&2
	exit 1
fi

if [[ $MODE == auto ]]; then
	# A desktop session now, or a desktop installed (setup run over SSH or from a
	# console on a desktop machine still needs the clipboard tools and fonts).
	if [[ -n ${DISPLAY:-}${WAYLAND_DISPLAY:-}${XDG_CURRENT_DESKTOP:-} ]] ||
		compgen -G "/usr/share/xsessions/*.desktop" >/dev/null ||
		compgen -G "/usr/share/wayland-sessions/*.desktop" >/dev/null; then
		MODE=desktop
	else
		MODE=server
	fi
fi

# ---------------------------------------------------------------------------
# Ubuntu-only steps
# ---------------------------------------------------------------------------

APT_PACKAGES=(
	build-essential # cc/make: Treesitter parsers, cargo builds, zsh from source
	ca-certificates curl wget git unzip xz-utils
	zsh
	python3-pip python3-venv # pynvim + libtmux for /usr/bin/python3 (treemux, tmux-window-name)
	fontconfig               # fc-list / fc-cache
	tmux                     # fallback until mise installs the latest
	libevent-dev libncurses-dev bison pkg-config # needed for mise to build tmux
	ncurses-term             # terminfo for xterm-kitty, wezterm, ... (tmux over ssh)
	locales                  # en_US.UTF-8, so icons and … render
	xdg-utils                # xdg-open: `open` on Linux, gh/git-open browser
	file less tree rsync     # used by aliases, fzf previews, cpv
	zstd p7zip-full          # extract / ua plugins, *.tar.zst backups
	htop                     # aliases (btop/btm come from mise)
	libnotify-bin            # notify-send: long-command notifications
	openssh-client           # ssh-agent setup in .zshrc
	xsel                     # clipboard fallback (ww, pbcopy) when xclip is missing
)
APT_DESKTOP_PACKAGES=(
	xclip wl-clipboard     # tmux/nvim copy to the system clipboard
	fonts-noto-color-emoji # kitty.conf symbol_map points emoji at it
	fonts-firacode         # plain Fira Code: rich export_svg -> PDF
)

# Run as root, through sudo, or not at all.
as_root() {
	if [[ $EUID -eq 0 ]]; then
		"$@"
	else
		sudo "$@"
	fi
}

can_sudo() {
	[[ $EUID -eq 0 ]] && return 0
	have sudo || return 1
	sudo -n true 2>/dev/null && return 0
	# Ask for the password only when someone is there to type it.
	[[ -t 0 ]] && sudo -v
}

step_apt() {
	section "apt packages ($MODE)"
	if [[ $SKIP_NETWORK -eq 1 || $NO_APT -eq 1 ]]; then
		log "Skipped ($([[ $NO_APT -eq 1 ]] && echo --no-apt || echo --skip-network))"
		return 0
	fi
	if ! have apt-get; then
		warn "apt-get not found (not Debian/Ubuntu?); install the equivalent of: ${APT_PACKAGES[*]}"
		return 0
	fi

	local -a wanted=("${APT_PACKAGES[@]}") missing=()
	[[ $MODE == desktop ]] && wanted+=("${APT_DESKTOP_PACKAGES[@]}")
	local pkg
	for pkg in "${wanted[@]}"; do
		dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q 'install ok installed' || missing+=("$pkg")
	done
	if [[ ${#missing[@]} -eq 0 ]]; then
		log "OK all ${#wanted[@]} packages installed"
		return 0
	fi

	log "Missing: ${missing[*]}"
	if [[ $DRY_RUN -eq 1 ]]; then
		printf '[dry-run] apt-get update && apt-get install -y %s\n' "${missing[*]}"
		return 0
	fi
	if ! can_sudo; then
		warn "No sudo: skipping apt. Ask an admin for: ${missing[*]} (everything else installs under \$HOME)"
		return 0
	fi
	run_step "apt-get update" as_root env DEBIAN_FRONTEND=noninteractive apt-get update -q || true
	run_step "apt-get install" as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y -q "${missing[@]}" || true
}

# Docker engine from Ubuntu's own repository. Separate from the apt list above
# so that a package name missing on some release can't block everything else.
step_docker() {
	section "Docker"
	if have docker; then
		log "OK $(docker --version)"
		return 0
	fi
	if [[ $SKIP_NETWORK -eq 1 || $NO_APT -eq 1 ]] || ! have apt-get; then
		log "Skipped (needs apt and network)"
		return 0
	fi
	if [[ $DRY_RUN -eq 1 ]]; then
		printf '[dry-run] apt-get install -y docker.io docker-compose-v2 docker-buildx; usermod -aG docker %s\n' "$USER"
		return 0
	fi
	if ! can_sudo; then
		warn "No sudo: ask an admin for 'sudo apt install docker.io'"
		return 0
	fi
	run_step "apt-get install docker.io" as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y -q docker.io || return 0
	local pkg
	for pkg in docker-compose-v2 docker-buildx; do
		as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y -q "$pkg" ||
			warn "$pkg is not available on this release"
	done
	# docker without sudo (this group is root-equivalent).
	[[ $EUID -eq 0 ]] || run_step "add $USER to the docker group" as_root usermod -aG docker "$USER" || true
	# Start the daemon on first use (docker.socket), not at every boot.
	if have systemctl && systemctl is-enabled docker.socket >/dev/null 2>&1; then
		as_root systemctl disable --quiet docker.service || true
	fi
	log "Log out and back in once so 'docker' works without sudo"
}

# en_US.UTF-8 for the prompt's …, Nerd Font icons and nvim (fresh servers
# often have only C/POSIX).
step_locale() {
	section "Locale"
	if locale -a 2>/dev/null | grep -qiE '^en_US\.utf-?8$'; then
		log "OK en_US.UTF-8"
		return 0
	fi
	if [[ $DRY_RUN -eq 1 ]]; then
		printf '[dry-run] locale-gen en_US.UTF-8 && update-locale LANG=en_US.UTF-8\n'
		return 0
	fi
	if have locale-gen && can_sudo; then
		run_step "locale-gen en_US.UTF-8" as_root locale-gen en_US.UTF-8 || true
		run_step "update-locale" as_root update-locale LANG=en_US.UTF-8 || true
	else
		warn "No en_US.UTF-8 locale and no sudo: symbols may look wrong (ask for: sudo locale-gen en_US.UTF-8)"
	fi
}

# Neovim and tmux must work even if mise could not install them (network/TLS
# trouble, a failed build). Neovim: the official release tarball under
# ~/.local (no sudo). tmux: apt's package when sudo is available.
step_essentials() {
	section "Neovim and tmux (fallbacks)"
	load_path
	if have nvim && nvim --version >/dev/null 2>&1; then
		log "OK $(nvim --version | head -1)"
	elif [[ $SKIP_NETWORK -eq 1 ]]; then
		warn "nvim missing; run without --skip-network to install it"
		HAD_ERRORS=1
	else
		local arch url dir="$HOME/.local/opt"
		case "$(uname -m)" in
		x86_64 | amd64) arch=x86_64 ;;
		aarch64 | arm64) arch=arm64 ;;
		*) arch="" ;;
		esac
		if [[ -z $arch ]]; then
			warn "No Neovim release for $(uname -m); install nvim by hand"
			HAD_ERRORS=1
		else
			url="https://github.com/neovim/neovim/releases/latest/download/nvim-linux-$arch.tar.gz"
			log "mise did not provide nvim; installing the release from $url"
			if [[ $DRY_RUN -eq 1 ]]; then
				printf '[dry-run] curl %s | tar -xz -C %s && ln -s .../bin/nvim ~/.local/bin/nvim\n' "$url" "$dir"
			else
				mkdir -p "$dir" "$HOME/.local/bin"
				rm -rf "$dir/nvim-linux-$arch"
				if curl -fsSL "$url" | tar -xz -C "$dir"; then
					ln -sfn "$dir/nvim-linux-$arch/bin/nvim" "$HOME/.local/bin/nvim"
					log "OK $("$HOME/.local/bin/nvim" --version | head -1)"
				else
					warn "Neovim download failed (network/TLS?). Check: date; sudo apt install --reinstall ca-certificates"
					HAD_ERRORS=1
				fi
			fi
		fi
	fi

	if have tmux && tmux -V >/dev/null 2>&1; then
		log "OK $(tmux -V)"
	elif [[ $SKIP_NETWORK -eq 0 && $NO_APT -eq 0 ]] && have apt-get && can_sudo; then
		run_step "apt-get install tmux" as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y -q tmux || true
	else
		warn "tmux missing: ask an admin for 'sudo apt install tmux', or re-run with network access"
		HAD_ERRORS=1
	fi
	load_path
}

# Without apt (no sudo, or --no-apt), build zsh + ncurses under ~/.local.
step_zsh() {
	section "zsh"
	if have zsh; then
		log "OK $(zsh --version)"
		return 0
	fi
	if [[ $SKIP_NETWORK -eq 1 ]]; then
		warn "zsh missing; run without --skip-network to build it under ~/.local"
		HAD_ERRORS=1
		return 0
	fi
	if ! have make || ! have cc; then
		warn "zsh is missing and there is no compiler to build it; install zsh (or build-essential) and re-run"
		HAD_ERRORS=1
		return 0
	fi
	log "Building zsh under ~/.local (a few minutes)..."
	run_step "oh-my-zsh/zsh-local-install.sh" bash "$DOTFILES_DIR/oh-my-zsh/zsh-local-install.sh" || true
	load_path
}

# tig, pv, chafa, poppler from conda-forge via pixi (no sudo); macOS gets the
# same from the Brewfile. Defined as a mise task in mise-config/config.toml.
step_extras() {
	section "Extras (pixi)"
	if [[ $SKIP_NETWORK -eq 1 ]]; then
		log "Skipped (--skip-network)"
		return 0
	fi
	if [[ -z $MISE_BIN && $DRY_RUN -eq 0 ]]; then
		warn "mise not found; skipping mise run install-extras"
		HAD_ERRORS=1
		return 0
	fi
	run_step "mise run install-extras" "${MISE_BIN:-mise}" -C "$HOME" run install-extras || true
}

# JetBrainsMono Nerd Font for the terminal (icons in nvim, the prompt, tmux).
step_fonts() {
	[[ $MODE == desktop ]] || return 0
	section "Fonts"
	if have fc-list && fc-list | grep -q 'JetBrainsMono Nerd Font'; then
		log "OK JetBrainsMono Nerd Font"
		return 0
	fi
	if [[ $SKIP_NETWORK -eq 1 ]]; then
		log "Skipped (--skip-network)"
		return 0
	fi
	local fontdir="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
	if [[ $DRY_RUN -eq 1 ]]; then
		printf '[dry-run] download JetBrainsMono.zip (nerd-fonts latest) into %s; fc-cache\n' "$fontdir"
		return 0
	fi
	local tmp
	tmp="$(mktemp -d)"
	if curl -fsSL -o "$tmp/JetBrainsMono.zip" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip &&
		mkdir -p "$fontdir" && unzip -oq "$tmp/JetBrainsMono.zip" '*.ttf' -d "$fontdir"; then
		if have fc-cache; then fc-cache -f "$fontdir" >/dev/null; fi
		log "Installed JetBrainsMono Nerd Font into $fontdir"
	else
		warn "JetBrainsMono Nerd Font download failed"
		HAD_ERRORS=1
	fi
	rm -rf "$tmp"
}

# chsh needs the password and zsh listed in /etc/shells; otherwise (no tty, or
# zsh built under ~/.local) launch zsh from ~/.bashrc instead.
step_login_shell() {
	section "Login shell"
	local zsh_bin current
	zsh_bin="$(command -v zsh || true)"
	current="$(getent passwd "$USER" 2>/dev/null | cut -d: -f7)"
	if [[ -z $zsh_bin ]]; then
		[[ $DRY_RUN -eq 1 ]] || warn "zsh not installed; login shell left as $current"
		return 0
	fi
	if [[ $(basename "$current") == zsh ]]; then
		log "OK $current"
		return 0
	fi
	if [[ $NO_CHSH -eq 1 ]]; then
		log "Skipped (--no-chsh); login shell is $current"
		return 0
	fi
	if grep -qx "$zsh_bin" /etc/shells 2>/dev/null && [[ -t 0 ]]; then
		log "Changing login shell to $zsh_bin (asks for your password)..."
		if run_step "chsh" chsh -s "$zsh_bin"; then
			return 0
		fi
	fi
	log "Launching zsh from ~/.bashrc instead (chsh unavailable here)"
	run_step "oh-my-zsh/launch-zsh-in-bash.sh" bash "$DOTFILES_DIR/oh-my-zsh/launch-zsh-in-bash.sh" || true
}

# Start each everyday tool for real, so a broken install shows up here and not
# the next time you type `tmux` or `nvim`.
verify_daily_tools() {
	local t out
	for t in zsh tmux nvim git node python3 rg fd fzf bat eza zoxide lazygit gh jq tig difft starship uv bun cargo docker kubectl; do
		if ! have "$t"; then
			check "$t" "MISSING"
			HAD_ERRORS=1
			continue
		fi
		case $t in
		tmux) out="$(tmux -V 2>&1)" ;;
		kubectl) out="$(kubectl version --client 2>&1 | head -1)" ;;
		*) out="$("$t" --version 2>&1 | head -1)" ;;
		esac
		if [[ $? -eq 0 && -n $out && $out != *ERROR* ]]; then
			check "$t" "$out ($(command -v "$t"))"
		else
			check "$t" "BROKEN: $out"
			HAD_ERRORS=1
		fi
	done
}

# Clipboard and helpers that zsh functions expect (ww, pbcopy, pbpaste, open).
verify_linux_helpers() {
	local clip=""
	have wl-copy && clip+="wl-copy "
	have xclip && clip+="xclip "
	have xsel && clip+="xsel "
	check clipboard "${clip:-none (ww/pbcopy use OSC 52 through the terminal)}"
	local t miss=""
	for t in xdg-open tree zstd 7z htop rsync notify-send pv; do
		have "$t" || miss+="$t "
	done
	if [[ -n $miss ]]; then
		check helpers "MISSING: $miss(apt install needs sudo)"
	else
		check helpers "OK xdg-open tree zstd 7z htop rsync notify-send pv"
	fi
}

verify_ubuntu() {
	local os
	os="$(. /etc/os-release 2>/dev/null && echo "$PRETTY_NAME" || true)"
	check os "${os:-unknown} ($MODE)"
	check shell "login shell: $(getent passwd "$USER" 2>/dev/null | cut -d: -f7)$(grep -q '# Launch ZSH in Bash' "$HOME/.bashrc" 2>/dev/null && echo ' (zsh launched from ~/.bashrc)')"
	if [[ $MODE == desktop ]]; then
		if have fc-list && fc-list | grep -q 'JetBrainsMono Nerd Font'; then
			check font "JetBrainsMono Nerd Font OK"
		else
			check font "JetBrainsMono Nerd Font MISSING"
			[[ $DRY_RUN -eq 1 || $SKIP_NETWORK -eq 1 ]] || HAD_ERRORS=1
		fi
		if have xclip || have wl-copy; then check clipboard "OK"; else check clipboard "no xclip/wl-copy (OSC 52 still works)"; fi
	fi
}

# ---------------------------------------------------------------------------

main() {
	local os
	os="$(. /etc/os-release 2>/dev/null && echo "$PRETTY_NAME" || true)"
	log "${os:-Linux} ($(uname -m)), $MODE mode, dotfiles at $DOTFILES_DIR"
	[[ $DRY_RUN -eq 1 ]] && log "Dry run: nothing will be changed"

	step_apt
	step_locale
	step_zsh
	load_path

	step_cleanup_legacy
	step_links "${LINUX_LINKS[@]}"

	step_user_tools
	step_mise
	step_essentials
	step_extras
	step_docker
	step_submodules
	step_rust
	step_nvim
	step_tmux
	step_terminfo
	step_claude
	step_completions

	step_fonts
	[[ $MODE != desktop ]] || update_terminals || true
	step_login_shell

	verify_common
	verify_ubuntu
	verify_daily_tools
	verify_linux_helpers
	finish
}

main
