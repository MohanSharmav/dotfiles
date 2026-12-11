# Make mise and its tools available before any startup scripts or plugins run.
export BUN_INSTALL="$HOME/.bun"
# Keep PATH free of duplicates: the first occurrence of a directory wins.
typeset -U path
# /usr/bin and /usr/local/bin are already in the system PATH; forcing them ahead
# would hide Homebrew's git, python3, curl and ssh.
export PATH="$HOME/.local/bin:$PATH:$BUN_INSTALL/bin:$HOME/.pixi/bin"
# Keep Linuxbrew last so its Python does not override other installations.
# Linux only: on macOS, every lookup under /home is slow.
if [[ $OSTYPE == linux* ]]; then
    export PATH="$PATH:/home/linuxbrew/.linuxbrew/bin"
fi
export LD_LIBRARY_PATH="$HOME/.local/lib:$LD_LIBRARY_PATH:/home/linuxbrew/.linuxbrew/lib"
export MANPATH="/usr/local/man:$HOME/.local/share/man:$MANPATH"

# Load other user tool paths first, so mise's selected versions take precedence.
if [[ -f "$HOME/.cargo/env" ]]; then
    source "$HOME/.cargo/env"
fi
# Homebrew's rustup is keg-only: cargo/rustc/rust-analyzer proxies live in its
# opt dir and nothing links them into PATH. `cargo install` puts tools (bacon, ...)
# in ~/.cargo/bin, which only exists as ~/.cargo/env with the sh.rustup.rs installer.
if [[ -d /opt/homebrew/opt/rustup/bin ]]; then
    export PATH="/opt/homebrew/opt/rustup/bin:$PATH"
fi
if [[ -d "$HOME/.cargo/bin" ]]; then
    export PATH="$HOME/.cargo/bin:$PATH"
fi
if [[ -f "$HOME/.deno/env" ]]; then
    source "$HOME/.deno/env"
fi
if [[ -d "$HOME/.dotnet/tools" ]]; then
    export PATH="$HOME/.dotnet/tools:$PATH"
fi

# Use the tool versions already installed; never go online to resolve
# "lts"/"latest" while you type commands. On a network that breaks TLS
# (proxy/firewall) that lookup printed "mise WARN failed to resolve tool
# version list for node ... TLS handshake eof" before commands.
# ./update.sh still checks online for new versions.
export MISE_PREFER_OFFLINE=1
if (($+commands[mise])); then
    # --shims: no `mise hook-env` process after every command
    eval "$(mise activate zsh --shims)"
fi

SSH_ENV="$HOME/.ssh/agent.env"

start_agent() {
    echo "Starting new ssh-agent..."

	if [[ $OSTYPE == "darwin"* ]]; then
		ssh-agent -t 14d >| "$SSH_ENV"
	else
		ssh-agent -t 3h >| "$SSH_ENV"
	fi
    chmod 600 "$SSH_ENV"
    . "$SSH_ENV" > /dev/null
}

is_agent_running() {
    if [ -z "$SSH_AGENT_PID" ]; then
        return 1
    fi

    # Check if process exists AND is actually ssh-agent
    if ps -p "$SSH_AGENT_PID" -o comm= | grep -q '^ssh-agent$'; then
        return 0
    else
        return 1
    fi
}

# If the file exists, source it and check if it's still valid
if [ -f "$SSH_ENV" ]; then
    . "$SSH_ENV" > /dev/null

    if ! is_agent_running; then
        start_agent
    fi
else
    start_agent
fi

# Path to your oh-my-zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time oh-my-zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME=""  # prompt is Starship (../starship.toml + custom/prompt.zsh)

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
HIST_STAMPS="yyyy-mm-dd"

# Would you like to use another custom folder than $ZSH/custom?
ZSH_CUSTOM="$HOME/.config/oh-my-zsh/custom"

# If you don't do this it will be initialised after everything.
# Can be a problem with custom mappings, like zsh-history-substring-search with Up/Down arrows.
ZVM_INIT_MODE=sourcing
# The plugin will auto execute this zvm_config function
# zvm_config() {
# 	if [[ $TERM == "wezterm" ]]; then
# 		# ZVM doesn't understand wezterm for cursor shape yet
# 		ZVM_TERM=xterm-256color
# 	fi
# }

ZVM_ESCAPE_KEYTIMEOUT=0.0
ZVM_KEYTIMEOUT=0.0

# zsh-autosuggestions re-wraps every widget before each prompt (~9 ms). All
# widgets exist by the first prompt, so wrap once then (speed first).
ZSH_AUTOSUGGEST_MANUAL_REBIND=1

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(
	fzf-tab
	git-open
	zsh-autosuggestions
	zsh-vi-mode
	# vi-mode
	# zsh-syntax-highlighting
	fast-syntax-highlighting  # colours commands, options, strings and paths as you type
	zsh-history-substring-search
	conda-zsh-completion
	# web-search
	cp						# cpv to rsync
	colored-man-pages
	# colorize
	# docker
	# encode64
	extract
	universalarchive		# ua tar.gz <file>
	fancy-ctrl-z			# Ctrl+z again to fg
	dirhistory				# Alt+Left/Right/Up to navigate dir history
	# jsontools
	tmux					# ta to attach to tmux session, ts to create new session
	gitignore				# gi python >> .gitignore
	git						# gst, ga, gc to status, add, and commit
	tig						# tis: tig status
	# gh
	fzf
	zoxide

	# The below are implemented on my own (customised)
	# copypath
	# copyfile
	# copybuffer				# Ctrl+o to copy shell line
)

export DISABLE_VENV_CD=1  # disable virtualenvwrapper plugin to automatically activate on cd

# VI_MODE_RESET_PROMPT_ON_MODE_CHANGE=false
# VI_MODE_SET_CURSOR=true

# Must set this before ZVM is sourced. (i.e. before oh-my-zsh.sh)
# It will be overridden by custom/env.zsh
export EDITOR='nvim'
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='TERM=wezterm nvim'
# else
#   export EDITOR='TERM=wezterm nvim'
# fi

# Extra completion functions must be on fpath before oh-my-zsh runs compinit
fpath+=~/.zfunc
source $ZSH/oh-my-zsh.sh

# User configuration

bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down
bindkey '^s' autosuggest-accept
bindkey '^ ' autosuggest-accept
bindkey '^[[C' forward-char
bindkey '^[OC' forward-char

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Compilation flags
# export ARCHFLAGS="-arch x86_64"

# Set personal aliases, overriding those provided by oh-my-zsh libs,
# plugins, and themes. Aliases can be placed here, though oh-my-zsh
# users are encouraged to define aliases within the ZSH_CUSTOM folder.
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"


# source $ZSH/oh-my-zsh.sh
# bindkey '^[[A' history-substring-search-up
# bindkey '^[[B' history-substring-search-down

# Built-in prompt: folder + git branch, no extra process per prompt (speed first).
# Set USE_STARSHIP=1 before this line to get the old Starship prompt back.
if [[ -n $USE_STARSHIP ]] && (( $+commands[starship] )); then
	eval "$(starship init zsh)"
else
	# Two lines:
	#    ~/Developer/family_accounting_agent    main
	#   ❯ your command          (❯ green after success, red after a failed command)
	# Folder = blue block, branch = purple block (only inside a git repo).
	# Speed: pure zsh. The branch is read straight from .git/HEAD ($(<file) does
	# not fork), so drawing the prompt starts no process at all, not even git.
	_prompt_git_branch() {
		_prompt_branch= _prompt_git=
		local dir=$PWD git head
		while :; do
			git=$dir/.git
			if [[ -d $git ]]; then
				break
			elif [[ -f $git ]]; then                # worktree / submodule
				head=$(<$git); git=${head#gitdir: }
				[[ $git == /* ]] || git=$dir/$git
				break
			fi
			[[ -z $dir || $dir == / ]] && return
			dir=${dir:h}
		done
		[[ -r $git/HEAD ]] || return
		head=$(<$git/HEAD)
		if [[ $head == 'ref: refs/heads/'* ]]; then
			_prompt_branch=${head#ref: refs/heads/}
		else
			_prompt_branch=${head[1,7]}               # detached HEAD: short hash
		fi
		_prompt_branch=${_prompt_branch//\%/%%}       # keep % literal in the prompt
		_prompt_git=" %K{$_c_git}%F{$_c_fg} $_prompt_branch %f%k"
	}
	autoload -Uz add-zsh-hook
	add-zsh-hook precmd _prompt_git_branch
	setopt prompt_subst

	# 256 colours: blue 33, purple 99, green 78, red 203. 8-colour terminals: basic ones.
	if (( ${terminfo[colors]:-8} >= 256 )); then
		_c_dir=33 _c_git=99 _c_ok=78 _c_err=203 _c_fg=15
	else
		_c_dir=blue _c_git=magenta _c_ok=green _c_err=red _c_fg=white
	fi
	# Folder: full path from ~, or …/last 3 folders when deeper than that.
	PROMPT="%B%K{$_c_dir}%F{$_c_fg} %(4~|…/%3~|%~) %f%k"'${_prompt_git}'
	PROMPT+=$'%b\n'"%B%(?.%F{$_c_ok}.%F{$_c_err})❯%f%b "
	RPROMPT=''
fi

# Auto activate conda or virtualenv when the current directory is a git repo with the same name as the conda env
# NOTE: This should be sourced at the end, so that other scripts don't override the conda env
git_root=$(git rev-parse --show-toplevel 2> /dev/null)
if [[ -n "$git_root" ]]; then
	basename_git_root=$(basename "$git_root")
	if [[ -d "$MINICONDA_PATH/envs/$basename_git_root" ]]; then
		# Before activating, deactivate any existing env
		while [[ -n "$VIRTUAL_ENV" ]]; do
			deactivate
		done
		while [[ -n "$CONDA_PREFIX" ]]; do
			conda deactivate
		done
		conda activate $basename_git_root
	fi
fi


zstyle ':completion:*' menu select

# WezTerm shell integration
# https://wezfurlong.org/wezterm/shell-integration.html
# However, OSC 133 previous and next commands are not working inside tmux.
# So, we disable semantic zones and use hard-wrapped prompt instead.
export WEZTERM_SHELL_SKIP_SEMANTIC_ZONES=1

# --- keep wezterm integration (cwd, vars, zones) ---
if [[ -r ~/.config/oh-my-zsh/wezterm.zsh ]]; then
  source ~/.config/oh-my-zsh/wezterm.zsh
fi

if [[ "$PROMPT" != *$'\e]133;A'* ]]; then
  # no gap between prompts
  # PROMPT=$'%{\e]133;A;cl=m;aid='$$'\a%}'"$PROMPT"$'%{\e]133;B\a%}'

  # start with new line
  PROMPT=$'%{\e]133;A;cl=m;aid='"$$"$'\a%}'"$PROMPT"$'%{\e]133;B\a%}'
fi

# Before each command, mark StartOutput
preexec() { printf '\e]133;C;\a'; }

# bun completions
[ -s "${BUN_INSTALL:-$HOME/.bun}/_bun" ] && source "${BUN_INSTALL:-$HOME/.bun}/_bun"

# If you want custom zsh settings not synced with dotfiles, put them in ~/.config/zsh/*.zsh
for custom_config ("$HOME"/.config/zsh/*.zsh(N)); do
	source "$custom_config"
done
unset custom_config
