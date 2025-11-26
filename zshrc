# Enable Powerlevel10k instant prompt (must be at top of .zshrc)
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi


###############################
# PATH Configuration (Consolidated)
###############################
export PNPM_HOME="$HOME/Library/pnpm"
export ANDROID_HOME="/Applications/android-sdk-mac_x86"
export PYENV_ROOT="$HOME/.pyenv"
export NVM_DIR="$HOME/.nvm"

# Consolidated PATH - all additions in one place
export PATH="\
$HOME/bin:\
$PNPM_HOME:\
/usr/bin:\
/usr/local/bin:\
$HOME/.local/bin:\
$HOME/.claude/local:\
/opt/homebrew/opt/libpq/bin:\
/Applications/screenpipe.app/Contents/MacOS:\
$HOME/.codeium/windsurf/bin:\
$HOME/Library/Python/3.9/bin:\
$PYENV_ROOT/bin:\
$HOME/.nvm/versions/node/v22.14.0/bin:\
$HOME/.console-ninja/.bin:\
$HOME/.cache/lm-studio/bin:\
$HOME/.bun/bin:\
$HOME/Documents/GitHub/claude-hooks-sdk/bin:\
$HOME/.opencode/bin:\
$HOME/.antigravity/antigravity/bin:\
$PATH"

###############################
# Homebrew Settings
###############################
export HOMEBREW_NO_AUTO_UPDATE=1      # Disable auto-update on every brew command
export HOMEBREW_NO_ENV_HINTS=1        # Hide the hint messages

###############################
# Environment Variables
###############################
if [ -z "$CODEX_SANDBOX" ]; then
  export JAVA_HOME=$(/usr/libexec/java_home)
fi
export SDKROOT=$(xcrun --show-sdk-path)
export DYLD_LIBRARY_PATH="/usr/local/lib:$DYLD_LIBRARY_PATH"
export REACT_EDITOR="cursor"
export LDFLAGS="-L/usr/local/opt/libpq/lib"
export CPPFLAGS="-I/usr/local/opt/libpq/include"
export NODE_OPTIONS="--max-old-space-size=16384"
export CODESURF_BIN_PATH=/Users/jkneen/Documents/GitHub/flows/opencode-stt/packages/opencode/dist/@codesurf/cli-darwin-arm64/bin/codesurf

###############################
# History Configuration
###############################
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000

###############################
# Shell Options
###############################
setopt AUTO_CD              # Change directory without cd
setopt EXTENDED_HISTORY     # Record timestamp of command
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_VERIFY
setopt SHARE_HISTORY        # Share history between sessions
setopt CORRECT              # Spell correction for commands
setopt NO_BEEP              # No beep on errors
setopt PROMPT_SUBST         # Enable prompt substitution
setopt INTERACTIVE_COMMENTS # Allow comments in interactive shell

###############################
# Source environment variables from .env file if it exists
###############################
if [ -f ~/.env ]; then
  set -a
  source ~/.env
  set +a
fi

###############################
# Shell Completion System (Consolidated)
###############################
# Set fpath BEFORE compinit
fpath=(/Users/jkneen/.docker/completions /opt/homebrew/share/zsh-completions $fpath)

autoload -Uz compinit
if [[ -n ${ZDOTDIR}/.zcompdump(#qN.mh+24) ]]; then
  compinit -C
else
  compinit
fi

###############################
# LAZY LOADING SETUP
###############################

# Function to lazy-load NVM
nvm() {
  unfunction nvm
  echo "🔄 Loading NVM environment..."
  [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
  [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
  nvm "$@"
}

# Lazy-load pyenv
pyenv() {
  unfunction pyenv
  echo "🔄 Loading pyenv environment..."
  eval "$(command pyenv init --path)"
  eval "$(command pyenv init -)"
  pyenv "$@"
}

# Lazy-load Homebrew (fixed)
brew() {
  unfunction brew
  eval "$(/opt/homebrew/bin/brew shellenv)"
  brew "$@"
}

###############################
# Auto-activate virtual environments
###############################
auto_activate_venv() {
  if [[ -d "venv" ]]; then
    source venv/bin/activate
  elif [[ -d ".venv" ]]; then
    source .venv/bin/activate
  fi
}
# Run on directory change
chpwd_functions+=(auto_activate_venv)
# Run on shell start
auto_activate_venv

###############################
# Aliases
###############################
# Navigation
alias ..="cd .."
alias ...="cd ../.."
alias ll="ls -la"

# Git
alias gl="git log --oneline --graph --decorate"
alias gs="git status"
alias gc="git checkout"

# Safety nets
alias rm="rm -i"
alias cp="cp -i"
alias mv="mv -i"

# Improved defaults
alias grep="grep --color=auto"
alias df="df -h"
alias du="du -h"
alias mkdir="mkdir -pv"

# Python
alias python="python3"
alias pip="pip3"

# Docker
alias dc="docker-compose"
alias dps="docker ps"
alias dex="docker exec -it"

# Task Master
alias tm='task-master'
alias taskmaster='task-master'

# Code editors
alias code-insiders="/Applications/Visual Studio Code - Insiders.app/Contents/Resources/app/bin/code"

# OpenHands CLI
alias openhands="uvx --python 3.12 --from openhands-ai openhands"
alias oh="uvx --python 3.12 --from openhands-ai openhands"

###############################
# External Sources & Completions
###############################

# Docker init
if [ -f ~/.docker/init-zsh.sh ]; then
  source ~/.docker/init-zsh.sh
fi

# Source powerlevel10k theme config if it exists
#[[ -f ~/.p10k.zsh ]] && source ~/.p10k.zsh

# Bun completions
[ -s "/Users/jkneen/.bun/_bun" ] && source "/Users/jkneen/.bun/_bun"

# Deno
. "/Users/jkneen/.deno/env"

# Local bin env
. "$HOME/.local/bin/env"

# Electron-forge completions
[[ -f /Users/jkneen/Documents/GitHub/flows/vcode/node_modules/tabtab/.completions/electron-forge.zsh ]] && \
  . /Users/jkneen/Documents/GitHub/flows/vcode/node_modules/tabtab/.completions/electron-forge.zsh

# Codebuff Local LLM Global Configuration
if [ -f ~/.config/manicode-local/global.env ]; then
  set -a
  source ~/.config/manicode-local/global.env
  set +a
fi

###############################
# Zsh Plugins
###############################
[[ -f /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] && \
  source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh

export ZSH_HIGHLIGHT_HIGHLIGHTERS_DIR=/opt/homebrew/share/zsh-syntax-highlighting/highlighters
[[ -f /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && \
  source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

###############################
# askshell - Multi-Backend Natural Language Commands
###############################
# Source the askshell module
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"
[[ -f "$DOTFILES_DIR/askshell.zsh" ]] && source "$DOTFILES_DIR/askshell.zsh"
