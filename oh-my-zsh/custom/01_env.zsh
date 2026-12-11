export TZ=Asia/Seoul

if [[ -d "$HOME/bin/miniforge3" ]]; then
	export MAMBA_ROOT_PREFIX="$HOME/bin/miniforge3"
elif [[ -d "$HOME/miniforge3" ]]; then
	export MAMBA_ROOT_PREFIX="$HOME/miniforge3"
elif [[ -d "$HOME/bin/miniconda3" ]]; then
	export MAMBA_ROOT_PREFIX="$HOME/bin/miniconda3"
elif [[ -d "$HOME/miniconda3" ]]; then
	export MAMBA_ROOT_PREFIX="$HOME/anaconda3"
elif [[ -d "$HOME/anaconda3" ]]; then
	export MAMBA_ROOT_PREFIX="$HOME/miniconda3"
elif [[ -d "/usr/local/Caskroom/miniforge/base" ]]; then
	# Mac Homebrew
	export MAMBA_ROOT_PREFIX="/usr/local/Caskroom/miniforge/base"
elif [[ -d "/usr/local/Caskroom/miniconda/base" ]]; then
	# Mac Homebrew
	export MAMBA_ROOT_PREFIX="/usr/local/Caskroom/miniconda/base"
fi

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
# __conda_setup="$("$MINICONDA_PATH/bin/conda" 'shell.zsh' 'hook' 2> /dev/null)"
# if [ $? -eq 0 ]; then
#     eval "$__conda_setup"
# else
#     if [ -f "$MINICONDA_PATH/etc/profile.d/conda.sh" ]; then
#         . "$MINICONDA_PATH/etc/profile.d/conda.sh"
#     else
#         export PATH="$MINICONDA_PATH/bin:$PATH"
#     fi
# fi
# unset __conda_setup
# if [ -f "$MINICONDA_PATH/etc/profile.d/mamba.sh" ]; then
#     . "$MINICONDA_PATH/etc/profile.d/mamba.sh"
# fi
# <<< conda initialize <<<

# >>> mamba initialize >>>
# !! Contents within this block are managed by 'mamba shell init' !!
export MAMBA_EXE="$MAMBA_ROOT_PREFIX/bin/mamba";
__mamba_setup="$("$MAMBA_EXE" shell hook --shell zsh --root-prefix "$MAMBA_ROOT_PREFIX" 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__mamba_setup"
else
    alias mamba="$MAMBA_EXE"  # Fallback on help from mamba activate
fi
unset __mamba_setup
# <<< mamba initialize <<<

if [[ $OSTYPE == "linux-gnu"* ]]; then
	export TERMINFO="$HOME/.local/share/terminfo" # tmux needs this
fi
export BAT_THEME="Dracula"

if (($+commands[nvim])); then
	export SUDO_EDITOR="$commands[nvim]"
fi

# setup fzf Ctrl+t and Alt+c
_fzf_preview_script="${0:A:h}/../scripts/fzf_preview.sh"
if (($+commands[fzf])); then
	if (($+commands[fd])); then
		export FZF_DEFAULT_OPTS='-m --bind ctrl-s:select-all,ctrl-d:deselect-all,ctrl-t:toggle-all,F2:up,F3:up,F5:down,F6:down,F7:accept'
		export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
		export FZF_CTRL_T_COMMAND='fd --type f --hidden --exclude .git'
		export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
	fi
	export FZF_CTRL_T_OPTS="--preview '$_fzf_preview_script {}'"
fi

# Inside tmux, home and end keys don't work
# https://stackoverflow.com/questions/18600188/home-end-keys-do-not-work-in-tmux
# Binding keys in tmux.conf works in neovim but doesn't in zsh or maybe zsh-vi-mode
# so we bind them here so it works in zsh as well.
bindkey "^[OF" end-of-line
bindkey "^[OH" beginning-of-line

# Force resetting TERM_PROGRAM to wezterm
# This is required to view images over ssh or maybe tmux
if [[ "$TERM" == "wezterm" ]]; then
	if [[ -z "$TERM_PROGRAM" ]]; then
		export TERM_PROGRAM=WezTerm
		export TERM_PROGRAM_VERSION=20251111-071056-118802c2
	fi
fi

## fzf-tab completion with preview for directories, codes, and images

# tmux popup window can't display images properly, thus disabled.
# zstyle ':fzf-tab:*' fzf-command ftb-tmux-popup
# zstyle ':fzf-tab:*' popup-min-size 1000 20

# Make fzf-tab always use a tall popup so preview doesn't shrink
zstyle ':fzf-tab:*' fzf-min-height 15

# NOTE: by default switch-group is f1 and f2, but we need to reserve f2 for knob.
zstyle ':fzf-tab:*' switch-group '<' '>'

# Same previewer as Ctrl-T, so image protocol, video seeking and PDF handling
# stay in one place. Set FZF_PREVIEW_IMG_BACKEND=kitty|sixel|none to override
# the terminal the previewer detects.
# zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -w $(( $(tput cols)/2 - 3 )) --color=always --git-ignore $realpath'
# off for speed (image/file preview on every Tab): zstyle ':fzf-tab:complete:*' fzf-preview "${(q)_fzf_preview_script} \"\$realpath\""

unset _fzf_preview_script

# Ignore some patterns in cd completion
# NOTE: fzf-tab only changes the UI of the completion, not the completion itself.
# So we need to change the zsh completion
# zstyle ':completion:*:*:cd:*:*' ignored-patterns '*__pycache__' '*.egg-info'
zstyle ':completion:*:*:*:*:*' ignored-patterns '*__pycache__' '*.egg-info'

# Move by word
# zsh-vi-mode may have overwritten the default key bindings
# so we need to rebind them (alt+f, alt+b)
bindkey '^[f' forward-word
bindkey '^[b' backward-word

# delete word (alt+backspace)
bindkey '^[^?' backward-kill-word

# dirhistory
function tmux_next_window() {
	if [[ -z "$TMUX" ]]; then
		return
	fi
	tmux select-window -t :+
}
function tmux_previous_window() {
	if [[ -z "$TMUX" ]]; then
		return
	fi
	tmux select-window -t :-
}
zle -N tmux_next_window
zle -N tmux_previous_window
bindkey "^[OR" tmux_previous_window  # F3, knob counter-clockwise
bindkey "^[OQ" tmux_previous_window  # F2, knob counter-clockwise (mac)
bindkey "^[[15~" tmux_next_window  # F5, knob clockwise
bindkey "^[[17~" tmux_next_window  # F6, knob clockwise
# bindkey "^[OR" dirhistory_zle_dirhistory_back  # F3, knob counter-clockwise
# bindkey "^[OQ" dirhistory_zle_dirhistory_back  # F2, knob counter-clockwise (mac)
# bindkey "^[[17~" dirhistory_zle_dirhistory_future  # F6, knob clockwise
# bindkey "^[[18~" dirhistory_zle_dirhistory_up  # F7, knob click 

# dircolors for coloring ls / eza
if command -v dircolors &> /dev/null; then
	eval "$(dircolors -b ~/.dircolors)"
elif command -v gdircolors &> /dev/null; then
	eval "$(gdircolors -b ~/.dircolors)"
fi

# Alt h, l for moving word by word
# NOTE: it even accepts the next word from zsh-autosuggestions
bindkey '^[l' forward-word
bindkey '^[h' backward-word

## zsh-vi-mode paste bug fix
# Symptom: When pasting in normal mode, the character 'g' is eaten.
# https://github.com/jeffreytse/zsh-vi-mode/issues/5
# This routes the start-of-bracketed-paste sequence (\e[200~) to a widget that flips to insert first
# so your paste is literal and no g is eaten.
# (This mirrors how "safe-paste" oh-my-zsh plugin handles bracketed paste transitions between keymaps.)

# Ensure bracketed paste widget exists
autoload -Uz bracketed-paste-magic
zle -N bracketed-paste bracketed-paste-magic

# In normal mode, switch to insert, then run bracketed paste
zvm_bracketed_paste_in_insert() {
  zle vi-insert
  zle bracketed-paste
}
zle -N zvm_bracketed_paste_in_insert

# Bind start-of-bracketed-paste in both keymaps
bindkey -M vicmd '^[[200~' zvm_bracketed_paste_in_insert
bindkey -M viins '^[[200~' bracketed-paste
## End of zsh-vi-mode paste bug fix

# ============================================================
# zsh-autosuggestions (history autosuggest) & vi-mode bindings
# ============================================================
# Grey suggestion while you type, from your history (all terminals share it):
#  1. history: the LATEST command that starts with what you typed
#     (newest wins, so re-running a command updates the suggestion)
#  2. completion: if history has nothing (new machine, new command), what Tab
#     would complete: file names, subcommands, options
export ZSH_AUTOSUGGEST_STRATEGY=(history completion)
export ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=100
# Async: the suggestion is computed in the background, so a slow completion
# (big repo, network folder) never delays the characters you type.
export ZSH_AUTOSUGGEST_USE_ASYNC=1
export ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#75715e'

# Hook into zsh-vi-mode so keybindings persist after vi-mode initialises
function zvm_after_init() {
  # Accept full autosuggestion:
  # - Right Arrow / End / Ctrl+e: move the cursor; at end of line they accept the suggestion
  # - Ctrl + Space (^  / ^@)
  # - Ctrl + s (^s)
  # - Ctrl + f (^f)
  # - Ctrl + e (^e)
  zvm_bindkey viins '^[[C' forward-char
  zvm_bindkey viins '^[OC' forward-char
  zvm_bindkey viins '^ ' autosuggest-accept
  zvm_bindkey viins '^@' autosuggest-accept
  zvm_bindkey viins '^s' autosuggest-accept
  zvm_bindkey viins '^f' autosuggest-accept
  zvm_bindkey viins '^e' end-of-line
  zvm_bindkey viins '^[[F' end-of-line  # End
  zvm_bindkey viins '^[OF' end-of-line  # End

  # Accept next word of autosuggestion:
  # - Alt + Right Arrow (^[[1;3C)
  # - Alt + f (^[f)
  # - Alt + l (^[l)
  zvm_bindkey viins '^[[1;3C' forward-word
  zvm_bindkey viins '^[[1;5C' forward-word      # Ctrl + Right Arrow
  zvm_bindkey viins '^[[1;5D' backward-word     # Ctrl + Left Arrow
  zvm_bindkey viins '^[[1;3D' backward-word     # Alt + Left Arrow
  zvm_bindkey viins '^[[D' backward-char
  zvm_bindkey viins '^[OD' backward-char
  zvm_bindkey viins '^[[H' beginning-of-line
  zvm_bindkey viins '^[OH' beginning-of-line
  zvm_bindkey viins '^[f' forward-word
  zvm_bindkey viins '^[l' forward-word
  zvm_bindkey viins '^[h' backward-word

  # History substring search
  zvm_bindkey viins '^[[A' history-substring-search-up
  zvm_bindkey viins '^[[B' history-substring-search-down
  zvm_bindkey vicmd 'k' history-substring-search-up
  zvm_bindkey vicmd 'j' history-substring-search-down
}

# ============================================================
# Colours (Monokai, same palette as kitty/WezTerm/tmux/Neovim)
# ============================================================
# Tab-completion lists: files coloured like `ls`, groups with yellow headers,
# the selected entry highlighted.
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
# Plain [group] text: fzf-tab prints %F{...} codes literally (it colours groups itself).
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*:messages' format '%F{magenta}-- %d --%f'
zstyle ':completion:*:warnings' format '%F{red}-- no matches --%f'
zstyle ':completion:*:corrections' format '%F{green}-- %d (errors: %e) --%f'
zstyle ':completion:*' group-name ''
zstyle ':fzf-tab:*' use-fzf-default-opts yes
zstyle ':fzf-tab:*' show-group full

# fzf (Ctrl-T, Ctrl-R, Alt-C and fzf-tab) in Monokai
export FZF_DEFAULT_OPTS="${FZF_DEFAULT_OPTS:-} --color=fg:#f8f8f2,bg:#272822,hl:#fd971f:bold,fg+:#f8f8f2,bg+:#49483e,hl+:#fd971f:bold,info:#e6db74,prompt:#a6e22e,pointer:#f92672,marker:#a6e22e,spinner:#ae81ff,header:#66d9ef,border:#75715e"

# bat (cat alias, fzf previews) and git delta in Monokai
export BAT_THEME="Monokai Extended"

# What you type (fast-syntax-highlighting), in Monokai
if (( ${+FAST_HIGHLIGHT_STYLES} )); then
	for _t in '' 'default:'; do
		FAST_HIGHLIGHT_STYLES[${_t}command]='fg=#a6e22e,bold'
		FAST_HIGHLIGHT_STYLES[${_t}hashed-command]='fg=#a6e22e,bold'
		FAST_HIGHLIGHT_STYLES[${_t}builtin]='fg=#a6e22e,bold'
		FAST_HIGHLIGHT_STYLES[${_t}function]='fg=#a6e22e,bold'
		FAST_HIGHLIGHT_STYLES[${_t}alias]='fg=#a1efe4,bold'
		FAST_HIGHLIGHT_STYLES[${_t}precommand]='fg=#a6e22e,underline'
		FAST_HIGHLIGHT_STYLES[${_t}reserved-word]='fg=#f92672,bold'
		FAST_HIGHLIGHT_STYLES[${_t}unknown-token]='fg=#f92672,bold,underline'
		FAST_HIGHLIGHT_STYLES[${_t}commandseparator]='fg=#f92672'
		FAST_HIGHLIGHT_STYLES[${_t}redirection]='fg=#f92672'
		FAST_HIGHLIGHT_STYLES[${_t}path]='fg=#f8f8f2,underline'
		FAST_HIGHLIGHT_STYLES[${_t}path-to-dir]='fg=#66d9ef,underline'
		FAST_HIGHLIGHT_STYLES[${_t}globbing]='fg=#fd971f'
		FAST_HIGHLIGHT_STYLES[${_t}single-hyphen-option]='fg=#fd971f'
		FAST_HIGHLIGHT_STYLES[${_t}double-hyphen-option]='fg=#fd971f'
		FAST_HIGHLIGHT_STYLES[${_t}single-quoted-argument]='fg=#e6db74'
		FAST_HIGHLIGHT_STYLES[${_t}double-quoted-argument]='fg=#e6db74'
		FAST_HIGHLIGHT_STYLES[${_t}dollar-quoted-argument]='fg=#e6db74'
		FAST_HIGHLIGHT_STYLES[${_t}variable]='fg=#ae81ff'
		FAST_HIGHLIGHT_STYLES[${_t}assign]='fg=#ae81ff'
		FAST_HIGHLIGHT_STYLES[${_t}comment]='fg=#75715e,italic'
	done
	unset _t
fi
