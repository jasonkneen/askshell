#!/bin/bash
# askshell Remote Installer
# Usage: curl -fsSL https://raw.githubusercontent.com/jasonkneen/askshell/main/install-remote.sh | bash

set -e

REPO="https://github.com/jasonkneen/askshell"
INSTALL_DIR="$HOME/.askshell"

echo "Installing askshell..."

# Clone or update
if [ -d "$INSTALL_DIR" ]; then
  echo "Updating existing installation..."
  cd "$INSTALL_DIR" && git pull
else
  echo "Downloading..."
  git clone --depth 1 "$REPO" "$INSTALL_DIR"
fi

# Add to zshrc if not already present
ZSHRC="$HOME/.zshrc"
SOURCE_LINE='[[ -f ~/.askshell/askshell.zsh ]] && source ~/.askshell/askshell.zsh'

if ! grep -q "askshell.zsh" "$ZSHRC" 2>/dev/null; then
  echo "" >> "$ZSHRC"
  echo "# askshell - Natural language to shell commands" >> "$ZSHRC"
  echo "$SOURCE_LINE" >> "$ZSHRC"
  echo "Added to ~/.zshrc"
fi

# Create default config
mkdir -p "$HOME/.config/askshell"
if [ ! -f "$HOME/.config/askshell/config" ]; then
  if [ -f "$INSTALL_DIR/config.template" ]; then
    cp "$INSTALL_DIR/config.template" "$HOME/.config/askshell/config"
  else
    cat > "$HOME/.config/askshell/config" << 'EOF'
ASKSHELL_BACKEND=ollama
ASKSHELL_HEADLESS=false
EOF
  fi
fi

echo ""
echo "✓ askshell installed!"
echo ""
echo "Restart your terminal or run: source ~/.zshrc"
echo ""
echo "Quick start:"
echo "  ask list files       # Natural language query"
echo "  askshell status      # Check backend status"
echo "  askshell             # Show help"
echo ""
echo "For local AI (recommended):"
echo "  brew install ollama"
echo "  ollama serve"
echo "  ollama pull codestral"
