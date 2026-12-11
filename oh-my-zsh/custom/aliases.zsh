if (($+commands[bat])); then
	alias cat='bat'
fi

if (($+commands[eza])); then
	# sl is defined in mistakes.zsh
	alias ls='eza --hyperlink auto'
	alias ll='eza -alF --hyperlink auto'
	alias la='eza -a --hyperlink auto'
	alias l='eza -F --hyperlink auto'
	alias lg='eza --git-ignore --hyperlink auto'
fi

if (($+commands[nvim])); then
	# vi is defined in mistakes.zsh
	alias v='nvim'
	alias vim='vim'
	alias vimdiff='nvim -d'
	alias vic='NVIM_APPNAME=nvim-coc nvim'
	alias lazyvim='NVIM_APPNAME=nvim-lazyvim nvim'
	alias csvi='nvim -u ~/.config/nvim/csv_init.lua'
	# alias svi='sudoedit'
	alias svi='sudo -e'
	alias dv='nvim +DiffviewOpen'
	alias ng='nvim +Neogit'
fi

alias src='omz reload'
alias ns='nvidia-smi'
alias rb='gio trash'

alias fx='fnox exec --'   # fx python script.py, fx uvx llm, ...

# One-letter shortcuts, either case. They are part of the repo, so every machine
# gets them from setup / update. Tab completion works through them.
# (`d` replaces Oh My Zsh's directory-stack list; `dirs -v` still shows it.)
alias g=git G=git
alias d=docker D=docker
alias k=kubectl K=kubectl
