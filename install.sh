#!/bin/bash
set -e

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "========================================="
echo "  askshell Installer"
echo "========================================="
echo ""

# Check for Homebrew
if ! command -v brew &> /dev/null; then
  echo "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

echo "Installing core dependencies..."
brew install zsh-autosuggestions zsh-syntax-highlighting

# AI Backend selection
echo ""
echo "========================================="
echo "  AI Backend Setup"
echo "========================================="
echo ""
echo "Available backends:"
echo "  1) Claude - uses claude CLI (OAuth) or ANTHROPIC_API_KEY"
echo "  2) GitHub Copilot - requires gh CLI + Copilot subscription"
echo "  3) OpenAI/Codex - uses codex CLI (OAuth) or OPENAI_API_KEY"
echo "  4) Ollama (local) - free, runs locally"
echo "  5) Gemini (Google) - requires GEMINI_API_KEY"
echo "  6) All of the above"
echo "  7) Skip AI setup"
echo ""
read -p "Which backends? [1-7, default: 4]: " ai_choice

install_ollama=false

case "$ai_choice" in
  1)
    default_backend="claude"
    ;;
  2)
    brew install gh
    gh auth login
    gh extension install github/gh-copilot
    default_backend="copilot"
    ;;
  3)
    default_backend="codex"
    ;;
  4|"")
    brew install ollama
    install_ollama=true
    default_backend="ollama"
    ;;
  5)
    default_backend="gemini"
    ;;
  6)
    brew install gh ollama
    gh auth login 2>/dev/null || true
    gh extension install github/gh-copilot 2>/dev/null || true
    install_ollama=true
    default_backend="ollama"
    ;;
  7)
    default_backend="ollama"
    ;;
  *)
    default_backend="ollama"
    ;;
esac

# Backup existing zshrc
if [ -f ~/.zshrc ] && [ ! -L ~/.zshrc ]; then
  backup_file=~/.zshrc.backup.$(date +%Y%m%d_%H%M%S)
  echo ""
  echo "Backing up existing .zshrc to $backup_file"
  cp ~/.zshrc "$backup_file"
fi

# Symlink zshrc
echo "Installing zshrc..."
ln -sf "$DOTFILES_DIR/zshrc" ~/.zshrc

# Create askshell config from the shared template (single source of truth)
mkdir -p ~/.config/askshell
if [ ! -f ~/.config/askshell/config ]; then
  if [ -f "$DOTFILES_DIR/config.template" ]; then
    cp "$DOTFILES_DIR/config.template" ~/.config/askshell/config
  else
    cat > ~/.config/askshell/config << EOF
ASKSHELL_BACKEND=$default_backend
ASKSHELL_HEADLESS=false
EOF
  fi
  if [ -n "$default_backend" ]; then
    sed -i.bak "s/^ASKSHELL_BACKEND=.*/ASKSHELL_BACKEND=$default_backend/" ~/.config/askshell/config
    rm -f ~/.config/askshell/config.bak
  fi
fi

# Start Ollama if installed
if [ "$install_ollama" = true ]; then
  echo ""
  echo "Starting Ollama and pulling model..."
  ollama serve &>/dev/null &
  sleep 2
  ollama pull codestral || true
fi

# Check for CLIs and API keys
echo ""
echo "========================================="
echo "  Backend Status"
echo "========================================="

check_backend() {
  local cli="$1"
  local key_name="$2"
  local backend="$3"

  if command -v "$cli" &>/dev/null; then
    echo "  $backend: ✓ $cli CLI found (OAuth)"
  elif [ -n "${!key_name}" ] || grep -q "$key_name" ~/.env 2>/dev/null; then
    echo "  $backend: ✓ $key_name found"
  else
    echo "  $backend: Install $cli CLI or set $key_name"
  fi
}

[ "$default_backend" = "claude" ] || [ "$ai_choice" = "6" ] && check_backend "claude" "ANTHROPIC_API_KEY" "Claude"
[ "$default_backend" = "codex" ] || [ "$ai_choice" = "6" ] && check_backend "codex" "OPENAI_API_KEY" "OpenAI"
[ "$default_backend" = "gemini" ] || [ "$ai_choice" = "6" ] && echo "  Gemini: $([ -n "$GEMINI_API_KEY" ] || grep -q GEMINI_API_KEY ~/.env 2>/dev/null && echo '✓ GEMINI_API_KEY found' || echo 'Set GEMINI_API_KEY')"

echo ""
echo "========================================="
echo "  Installation Complete!"
echo "========================================="
echo ""
echo "Restart your terminal or run: source ~/.zshrc"
echo ""
echo "askshell Commands:"
echo "  ask <query>         Natural language to command"
echo "  ask! <query>        Headless mode (no confirmation)"
echo "  ?claude <query>     Force Claude"
echo "  ?copilot <query>    Force GitHub Copilot"
echo "  ?codex <query>      Force OpenAI"
echo "  ?ollama <query>     Force local Ollama"
echo "  ?gemini <query>     Force Gemini"
echo "  askshell            Show help"
echo "  askshell config     Edit config"
echo "  askshell backend X  Set default backend"
echo ""
