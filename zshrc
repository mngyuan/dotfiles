source ~/git/dotfiles/aliases
if [ -n "$ADMINSCRIPTS" ]; then
  source "$ADMIN_SCRIPTS"/master.zshrc
fi

test -e "${HOME}/.iterm2_shell_integration.zsh" && source "${HOME}/.iterm2_shell_integration.zsh"

# ssh logins and some terminals on linux don't get an ssh-agent, so share one
# persistent agent across shells at a fixed socket. keys get loaded on first use
# via AddKeysToAgent in ssh_config.
if [[ -z "$SSH_AUTH_SOCK" && "$(uname)" == "Linux" && -n "$XDG_RUNTIME_DIR" ]]; then
  export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.sock"
  ssh-add -l >/dev/null 2>&1
  # exit 2 means no agent answering on the socket (1 just means no keys loaded)
  if [[ $? -eq 2 ]]; then
    rm -f "$SSH_AUTH_SOCK"
    ssh-agent -a "$SSH_AUTH_SOCK" >/dev/null
  fi
fi

# save a shitload of lines
HISTSIZE=130000 SAVEHIST=130000
# vi mode
bindkey -v
# make ctrl-h and backspace work after exiting command mode
bindkey '^?' backward-delete-char
bindkey '^h' backward-delete-char
# incremental search backwards with vi mode
bindkey "^R" history-incremental-search-backward
# allow ctrl-a and ctrl-e to move to beginning/end of line
bindkey '^a' beginning-of-line
bindkey '^e' end-of-line

# =========== fb ===========
# kill stale mosh sessions
if [ -d ~/../engshare ]; then
  kill $(who |grep mosh |grep -v via | gawk 'match($0, /\[([0-9]*)\]/, a) {print a[1]}') > /dev/null 2>&1
fi
if [[ -a "/usr/facebook/ops/rc/master.zshrc" ]]; then
  source /usr/facebook/ops/rc/master.zshrc
fi

function vi_mode_prompt_info() {
  echo "${${KEYMAP/vicmd/$MODE_INDICATOR}/(main|viins)/}"
}

# define right prompt, if it wasn't defined by a theme
if [[ "$RPS1" == "" && "$RPROMPT" == "" ]]; then
  RPS1='$(vi_mode_prompt_info)'
fi

# This speeds up pasting w/ autosuggest
# https://github.com/zsh-users/zsh-autosuggestions/issues/238
pasteinit() {
  OLD_SELF_INSERT=${${(s.:.)widgets[self-insert]}[2,3]}
  zle -N self-insert url-quote-magic # I wonder if you'd need `.url-quote-magic`?
}

pastefinish() {
  zle -N self-insert $OLD_SELF_INSERT
}
zstyle :bracketed-paste-magic paste-init pasteinit
zstyle :bracketed-paste-magic paste-finish pastefinish

# docker completions; has to be before compinit runs below
fpath=($HOME/.docker/completions $fpath)

# oh-my-zsh options below
if [[ -d "$HOME/.oh-my-zsh" ]]; then
  # Path to your oh-my-zsh installation.
  export ZSH=$HOME/.oh-my-zsh

  # Set name of the theme to load.
  # Look in ~/.oh-my-zsh/themes/
  # Optionally, if you set this to "random", it'll load a random theme each
  # time that oh-my-zsh is loaded.
  ZSH_THEME="robbyrussell"

  # Uncomment the following line to use case-sensitive completion.
  # CASE_SENSITIVE="true"

  # Uncomment the following line to disable bi-weekly auto-update checks.
  # DISABLE_AUTO_UPDATE="true"

  # Uncomment the following line to change how often to auto-update (in days).
  # export UPDATE_ZSH_DAYS=13

  # Uncomment the following line to disable colors in ls.
  # DISABLE_LS_COLORS="true"

  # Uncomment the following line to disable auto-setting terminal title.
  # DISABLE_AUTO_TITLE="true"

  # Uncomment the following line to enable command auto-correction.
  # ENABLE_CORRECTION="true"

  # Uncomment the following line to display red dots whilst waiting for completion.
  # COMPLETION_WAITING_DOTS="true"

  # Uncomment the following line if you want to disable marking untracked files
  # under VCS as dirty. This makes repository status check for large repositories
  # much, much faster.
  # DISABLE_UNTRACKED_FILES_DIRTY="true"

  # Uncomment the following line if you want to change the command execution time
  # stamp shown in the history command output.
  # The optional three formats: "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
  # HIST_STAMPS="mm/dd/yyyy"

  # Would you like to use another custom folder than $ZSH/custom?
  # ZSH_CUSTOM=/path/to/new-custom-folder

  # Which plugins would you like to load? (plugins can be found in ~/.oh-my-zsh/plugins/*)
  # Custom plugins may be added to ~/.oh-my-zsh/custom/plugins/
  # Example format: plugins=(rails git textmate ruby lighthouse)
  # Add wisely, as too many plugins slow down shell startup.
  plugins=(
    autojump
    brew
    colored-man-pages
    colorize
    cp
    git
    heroku
    macos
    rbenv
    tmux
    tmuxinator
    zsh-autosuggestions
    zsh-completions
    zsh-syntax-highlighting # has to be last
    history-substring-search # has to be after syntax highlighting
  )

  # zsh distrusts completions owned by another user, so skip that check when brew
  # belongs to a different account (e.g. the admin user on a shared mac)
  if [[ -d /opt/homebrew && ! -O /opt/homebrew ]]; then
    ZSH_DISABLE_COMPFIX=true
  fi

  # User configuration
  source $ZSH/oh-my-zsh.sh

  # You may need to manually set your language environment
  # export LANG=en_US.UTF-8

  # Preferred editor for local and remote sessions
  # if [[ -n $SSH_CONNECTION ]]; then
  #   export EDITOR='vim'
  # else
  #   export EDITOR='mvim'
  # fi

  # Compilation flags
  # export ARCHFLAGS="-arch x86_64"

  # ssh
  # export SSH_KEY_PATH="~/.ssh/dsa_id"

  # Set personal aliases, overriding those provided by oh-my-zsh libs,
  # plugins, and themes. Aliases can be placed here, though oh-my-zsh
  # users are encouraged to define aliases within the ZSH_CUSTOM folder.
  # For a full list of active aliases, run `alias`.
  #
  # Example aliases
  # alias zshconfig="mate ~/.zshrc"
  # alias ohmyzsh="mate ~/.oh-my-zsh"
  local ret_status="%(?:%{$fg_bold[green]%}➜ :%{$fg_bold[red]%}➜ %s)"
  PROMPT='%{$reset_color%}%{$FG[248]%}%~ %{$fg_bold[blue]%}$(git_prompt_info)%{$fg_bold[blue]%} ${ret_status}%{$fg_bold[green]%}%p % %{$reset_color%}'
  # nice git rprompt: 8+3-2*
  #setopt PROMPT_SUBST
  #function get_rprompt() {
    #RPROMPT_GIT_SHORTSTAT="$(git diff --shortstat --cached)"
    #RPROMPT_GIT_ADDITIONS="$(echo $RPROMPT_GIT_SHORTSTAT | awk '{print $4}')"
    #RPROMPT_GIT_DELETIONS="$(echo $RPROMPT_GIT_SHORTSTAT | awk '{print $6}')"
    #RPROMPT_GIT_FILESCHAN="$(echo $RPROMPT_GIT_SHORTSTAT | awk '{print $1}')"
    #RPROMPT="(%{$FG[010]%}$RPROMPT_GIT_ADDITIONS+%{$FG[009]%}$RPROMPT_GIT_DELETIONS-%{$FG[011]%}$RPROMPT_GIT_FILESCHAN*%{$reset_color%})"
    #return RPROMPT;
  #}
  #RPROMPT='$(get_rprompt)'

  ZSH_THEME_GIT_PROMPT_PREFIX="⎇ (%{$FG[045]%}"
  ZSH_THEME_GIT_PROMPT_SUFFIX="%{$reset_color%}"
  ZSH_THEME_GIT_PROMPT_DIRTY="%{$fg[blue]%})
%{$fg[yellow]%}✗%{$reset_color%}"
  ZSH_THEME_GIT_PROMPT_CLEAN="%{$fg[blue]%})
%{$reset_color%}"
else
  # oh-my-zsh normally runs compinit; -i skips insecure files without prompting
  autoload -Uz compinit
  compinit -i
fi


export NODE_REPL_HISTORY="~/.node_repl_history"
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$('/opt/homebrew/Caskroom/miniconda/base/bin/conda' 'shell.zsh' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "/opt/homebrew/Caskroom/miniconda/base/etc/profile.d/conda.sh" ]; then
        . "/opt/homebrew/Caskroom/miniconda/base/etc/profile.d/conda.sh"
    else
        export PATH="/opt/homebrew/Caskroom/miniconda/base/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<

if [[ -a "${HOME}/.ghcup/env" ]]; then
  source ${HOME}/.ghcup/env
fi
# Entry point for Depthai demo app, enables to run <depthai_launcher> in terminal
export PATH=$PATH:/Users/liuyue/Luxonis/depthai/entrypoint
if [ -d "/opt/homebrew/opt/ruby/bin" ]; then
  export PATH=/opt/homebrew/opt/ruby/bin:$PATH
  export PATH=`gem environment gemdir`/bin:$PATH
fi

export PLAYDATE_SDK_PATH="$HOME/Developer/PlaydateSDK"

# bun completions
[ -s "/Users/mngyuan/.bun/_bun" ] && source "/Users/mngyuan/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"


# Added by Antigravity CLI installer
export PATH="/Users/kevin.lee/.local/bin:$PATH"
