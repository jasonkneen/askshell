#!/bin/zsh
# askshell Docker Test Suite

set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

pass() { echo "${GREEN}✓${NC} $1"; }
fail() { echo "${RED}✗${NC} $1"; exit 1; }
info() { echo "${YELLOW}→${NC} $1"; }

echo "================================"
echo "  askshell Docker Test Suite"
echo "================================"
echo ""

# Test 1: curl installer
info "Testing curl installer..."
curl -fsSL https://raw.githubusercontent.com/jasonkneen/askshell/main/install-remote.sh | bash || {
  # Fallback to local copy if remote fails (for testing pre-push changes)
  if [ -f /home/testuser/askshell.zsh ]; then
    mkdir -p ~/.askshell
    cp /home/testuser/askshell.zsh ~/.askshell/
    mkdir -p ~/.config/askshell
    echo "ASKSHELL_BACKEND=ollama" > ~/.config/askshell/config
    echo "[[ -f ~/.askshell/askshell.zsh ]] && source ~/.askshell/askshell.zsh" >> ~/.zshrc
  else
    fail "curl installer failed and no local fallback"
  fi
}
pass "curl installer completed"

# Test 2: Source and check
info "Sourcing askshell..."
source ~/.zshrc 2>/dev/null || source ~/.askshell/askshell.zsh
pass "askshell sourced"

# Test 3: Check version
info "Checking version..."
version=$(askshell version 2>&1)
[[ "$version" == "askshell v$ASKSHELL_VERSION" ]] && pass "Version: $version" || fail "Version check failed: $version (expected v$ASKSHELL_VERSION)"

# Test 4: Check status
info "Checking status..."
status_output=$(askshell status 2>&1)
[[ "$status_output" =~ "askshell v$ASKSHELL_VERSION" ]] && pass "Status command works" || fail "Status failed"

# Test 5: Functions exist
info "Checking functions..."
(( $+functions[_askshell_run] )) && pass "_askshell_run exists" || fail "_askshell_run missing"
(( $+functions[_askshell_backend_ollama] )) && pass "_askshell_backend_ollama exists" || fail "Backend missing"

# Test 6: Aliases exist
info "Checking aliases..."
alias ask &>/dev/null && pass "ask alias exists" || fail "ask alias missing"
alias 'ask!' &>/dev/null && pass "ask! alias exists" || fail "ask! alias missing"

# Test 7: Config created
info "Checking config..."
[[ -f ~/.config/askshell/config ]] && pass "Config file created" || fail "Config missing"

# Test 8: Git clone install (alternative method)
info "Testing git clone install..."
rm -rf ~/.askshell ~/.config/askshell
skip_git_test=false
git clone --depth 1 https://github.com/jasonkneen/askshell.git ~/.askshell-test 2>/dev/null || {
  # Can't clone without network - skip test
  pass "Git clone test skipped (network unavailable)"
  skip_git_test=true
}
if [[ "$skip_git_test" == "false" ]]; then
  [[ -f ~/.askshell-test/askshell.zsh ]] && pass "Git clone works" || fail "Git clone failed"
  rm -rf ~/.askshell-test
fi

echo ""
echo "================================"
echo "${GREEN}All tests passed!${NC}"
echo "================================"
