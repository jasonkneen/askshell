#!/bin/zsh
# askshell Test Suite v1.0.0

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASSED=0
FAILED=0

pass() { echo "${GREEN}✓${NC} $1"; ((PASSED++)); }
fail() { echo "${RED}✗${NC} $1"; ((FAILED++)); }
skip() { echo "${YELLOW}○${NC} $1 (skipped)"; }

echo "askshell Test Suite v1.0.0"
echo "=========================="
echo ""

# Source the module
SCRIPT_DIR="${0:A:h}"
source "$SCRIPT_DIR/askshell.zsh" 2>/dev/null
if [[ $? -eq 0 ]]; then
  pass "Module loads"
else
  fail "Failed to source askshell.zsh"
  exit 1
fi

# Test config
echo ""
echo "Config Tests"
echo "------------"
[[ -n "$ASKSHELL_BACKEND" ]] && pass "Backend: $ASKSHELL_BACKEND" || fail "Backend not set"
[[ -n "$ASKSHELL_HEADLESS" ]] && pass "Headless: $ASKSHELL_HEADLESS" || fail "Headless not set"
[[ -n "$ASKSHELL_OLLAMA_MODEL" ]] && pass "Ollama model: $ASKSHELL_OLLAMA_MODEL" || fail "Ollama model not set"

# Test functions exist
echo ""
echo "Function Tests"
echo "--------------"
(( $+functions[_askshell_backend_claude] )) && pass "Claude backend fn" || fail "Claude backend missing"
(( $+functions[_askshell_backend_codex] )) && pass "Codex backend fn" || fail "Codex backend missing"
(( $+functions[_askshell_backend_ollama] )) && pass "Ollama backend fn" || fail "Ollama backend missing"
(( $+functions[_askshell_backend_copilot] )) && pass "Copilot backend fn" || fail "Copilot backend missing"
(( $+functions[_askshell_backend_gemini] )) && pass "Gemini backend fn" || fail "Gemini backend missing"
(( $+functions[_askshell_backend_openrouter] )) && pass "OpenRouter backend fn" || fail "OpenRouter backend missing"
(( $+functions[askshell] )) && pass "askshell command" || fail "askshell missing"
(( $+functions[_askshell_run] )) && pass "_askshell_run fn" || fail "_askshell_run missing"

# Test aliases
echo ""
echo "Alias Tests"
echo "-----------"
alias ask &>/dev/null && pass "ask alias" || fail "ask alias missing"
alias '?' &>/dev/null && pass "? alias" || fail "? alias missing"
alias '!!' &>/dev/null && pass "!! alias" || fail "!! alias missing"

# Functional tests - actual API calls
echo ""
echo "Functional Tests (API Calls)"
echo "----------------------------"

# Test query: "echo hello" should return something with echo
TEST_QUERY="print hello world"

# Ollama functional test
if curl -s http://localhost:11434/api/tags &>/dev/null; then
  pass "Ollama running"
  result=$(_askshell_backend_ollama "$TEST_QUERY" 2>/dev/null)
  if [[ -n "$result" && "$result" != "null" ]]; then
    [[ "$result" =~ (echo|printf|print) ]] && pass "Ollama: '$result'" || fail "Ollama unexpected: '$result'"
  else
    fail "Ollama empty response"
  fi
else
  skip "Ollama not running"
fi

# Codex functional test
if [[ -f ~/.codex/auth.json ]] && python3 -c "import json; f=open('$HOME/.codex/auth.json'); d=json.load(f); t=d.get('tokens',{}).get('access_token',''); exit(0 if t else 1)" 2>/dev/null; then
  pass "Codex OAuth token"
  result=$(_askshell_backend_codex "$TEST_QUERY" 2>/dev/null)
  if [[ "$result" =~ "quota" ]]; then
    skip "Codex quota exceeded (billing issue)"
  elif [[ -n "$result" && "$result" != "null" && ! "$result" =~ "Error:" ]]; then
    [[ "$result" =~ (echo|printf|print) ]] && pass "Codex: '$result'" || fail "Codex unexpected: '$result'"
  else
    fail "Codex failed: '$result'"
  fi
else
  skip "Codex not configured"
fi

# Claude functional test
if [[ -n "$ANTHROPIC_API_KEY" ]]; then
  pass "Claude API key"
  result=$(_askshell_backend_claude "$TEST_QUERY" 2>/dev/null)
  if [[ -n "$result" && "$result" != "null" ]]; then
    [[ "$result" =~ (echo|printf|print) ]] && pass "Claude: '$result'" || fail "Claude unexpected: '$result'"
  else
    fail "Claude empty response"
  fi
else
  skip "Claude not configured"
fi

# Copilot functional test
if command -v gh &>/dev/null && gh auth status &>/dev/null 2>&1; then
  pass "Copilot OAuth"
  # Copilot is interactive, skip functional test
  skip "Copilot (interactive, manual test required)"
else
  skip "Copilot not configured"
fi

# Gemini functional test
if [[ -n "$GEMINI_API_KEY" ]]; then
  pass "Gemini API key"
  result=$(_askshell_backend_gemini "$TEST_QUERY" 2>/dev/null)
  if [[ -n "$result" && "$result" != "null" ]]; then
    [[ "$result" =~ (echo|printf|print) ]] && pass "Gemini: '$result'" || fail "Gemini unexpected: '$result'"
  else
    fail "Gemini empty response"
  fi
else
  skip "Gemini not configured"
fi

# OpenRouter functional test
if [[ -n "$OPENROUTER_API_KEY" ]]; then
  pass "OpenRouter API key"
  result=$(_askshell_backend_openrouter "$TEST_QUERY" 2>/dev/null)
  if [[ -n "$result" && "$result" != "null" && ! "$result" =~ "Error:" ]]; then
    [[ "$result" =~ (echo|printf|print) ]] && pass "OpenRouter: '$result'" || fail "OpenRouter unexpected: '$result'"
  else
    fail "OpenRouter failed: '$result'"
  fi
else
  skip "OpenRouter not configured"
fi

# Integration test - full pipeline
echo ""
echo "Integration Tests"
echo "-----------------"

# Test askshell status
status_out=$(askshell status 2>&1)
[[ "$status_out" =~ "askshell v1.0.0" ]] && pass "askshell status" || fail "askshell status broken"

# Test askshell version
version_out=$(askshell version 2>&1)
[[ "$version_out" == "askshell v1.0.0" ]] && pass "askshell version" || fail "askshell version broken"

# Summary
echo ""
echo "=========================="
echo "Results: ${GREEN}$PASSED passed${NC}, ${RED}$FAILED failed${NC}"
echo ""

[[ $FAILED -eq 0 ]]
