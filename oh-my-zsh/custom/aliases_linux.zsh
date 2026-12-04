# macOS commands on Linux, so the same muscle memory works on every machine.
#   pbcopy   copy stdin (or files/text, like ww) to the clipboard
#   pbpaste  print the clipboard
#   open     open a file, folder or URL with the desktop's default app
[[ $OSTYPE == linux* ]] || return 0

# Copy: same as ww (wl-copy / xclip / xsel, or OSC 52 over ssh or without a desktop).
if ! (( $+commands[pbcopy] )); then
	pbcopy() { ww "$@" 2>/dev/null; }
fi

if ! (( $+commands[pbpaste] )); then
	pbpaste() {
		if [[ -n $WAYLAND_DISPLAY ]] && (( $+commands[wl-paste] )); then
			wl-paste --no-newline
		elif [[ -n $DISPLAY ]] && (( $+commands[xclip] )); then
			xclip -out -selection clipboard
		elif [[ -n $DISPLAY ]] && (( $+commands[xsel] )); then
			xsel --clipboard --output
		elif [[ -n $TMUX ]]; then
			# No desktop clipboard here (ssh, server): tmux's last copy.
			tmux save-buffer -
		else
			echo "pbpaste: no clipboard tool (install wl-clipboard or xclip) and not in tmux" >&2
			return 1
		fi
	}
fi

# Ubuntu's /usr/bin/open is openvt (virtual consoles), not this, so always replace it.
if (( $+commands[xdg-open] )); then
	open() {
		local target
		for target in "${@:-.}"; do
			xdg-open "$target" >/dev/null 2>&1 &!
		done
	}
fi
