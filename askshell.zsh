###############################
# askshell v1.0.0 - Natural Language to Shell Commands
###############################
# Usage:
#   ask show me large files         # Uses default backend
#   ask! show me large files        # Headless (no confirm)
#   ?claude show me large files     # Force Claude
#   ?codex show me large files      # Force OpenAI
#   ?ollama show me large files     # Force Ollama (local)
#
# Config: ~/.config/askshell/config
# Repo: https://github.com/jkneen/askshell

ASKSHELL_VERSION="1.0.0"
ASKSHELL_CONFIG_DIR="$HOME/.config/askshell"
ASKSHELL_CONFIG="$ASKSHELL_CONFIG_DIR/config"

# Spinner for loading
_askshell_spinner() {
  local pid=$1
  local spinchars='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
  local i=0
  tput civis  # Hide cursor
  while kill -0 $pid 2>/dev/null; do
    printf "\r  %s Thinking..." "${spinchars:$i:1}"
    i=$(( (i + 1) % 10 ))
    sleep 0.1
  done
  printf "\r\033[K"  # Clear line
  tput cnorm  # Show cursor
}

# Initialize config if missing
_askshell_init() {
  if [[ ! -f "$ASKSHELL_CONFIG" ]]; then
    mkdir -p "$ASKSHELL_CONFIG_DIR"
    cat > "$ASKSHELL_CONFIG" << 'EOF'
# askshell Configuration
# Default backend: claude, copilot, codex, ollama, gemini, openrouter
ASKSHELL_BACKEND=ollama

# Headless mode (no confirmation): true/false
ASKSHELL_HEADLESS=true

# Ollama model (for local inference)
ASKSHELL_OLLAMA_MODEL=codestral:latest

# Gemini model
ASKSHELL_GEMINI_MODEL=gemini-2.0-flash

# OpenRouter model (access to multiple providers)
ASKSHELL_OPENROUTER_MODEL=anthropic/claude-haiku-4.5
EOF
  fi
  source "$ASKSHELL_CONFIG"
}

# Backend: Claude (Anthropic)
_askshell_backend_claude() {
  local query="$1"
  local prompt="Convert to a shell command for macOS/zsh. Reply with ONLY the command, no explanation, no markdown, no backticks. Directory: $(pwd). Query: $query"

  if [[ -n "$ANTHROPIC_API_KEY" ]]; then
    local response=$(curl -s https://api.anthropic.com/v1/messages \
      -H "Content-Type: application/json" \
      -H "x-api-key: $ANTHROPIC_API_KEY" \
      -H "anthropic-version: 2023-06-01" \
      -d "{
        \"model\": \"claude-sonnet-4-20250514\",
        \"max_tokens\": 200,
        \"messages\": [{
          \"role\": \"user\",
          \"content\": \"$prompt\"
        }]
      }" 2>/dev/null)
    echo "$response" | grep -o '"text":"[^"]*"' | head -1 | sed 's/"text":"//;s/"$//' | sed 's/\\n/\n/g'
    return
  fi

  echo "Error: Set ANTHROPIC_API_KEY in ~/.env"
  return 1
}

# Backend: GitHub Copilot
_askshell_backend_copilot() {
  local query="$1"
  command -v gh &>/dev/null || { echo "Error: gh CLI not installed"; return 1; }
  gh copilot suggest -t shell "$query" 2>/dev/null | tail -1
}

# Backend: OpenAI/Codex
_askshell_backend_codex() {
  local query="$1"
  local prompt="Convert to a shell command for macOS/zsh. Reply with ONLY the command, no explanation. Directory: $(pwd). Query: $query"
  local token=""

  # Try OAuth token from codex CLI first (nested JSON structure)
  if [[ -f ~/.codex/auth.json ]]; then
    token=$(python3 -c "import json; f=open('$HOME/.codex/auth.json'); d=json.load(f); print(d.get('tokens',{}).get('access_token',''))" 2>/dev/null)
  fi

  # Fallback to API key
  [[ -z "$token" ]] && token="$OPENAI_API_KEY"

  if [[ -n "$token" ]]; then
    local response=$(curl -s https://api.openai.com/v1/chat/completions \
      -H "Content-Type: application/json" \
      -H "Authorization: Bearer $token" \
      -d "{
        \"model\": \"gpt-4o-mini\",
        \"max_tokens\": 200,
        \"messages\": [{
          \"role\": \"system\",
          \"content\": \"Convert natural language to shell commands for macOS/zsh. Reply with ONLY the command, no explanation.\"
        },{
          \"role\": \"user\",
          \"content\": \"$prompt\"
        }]
      }" 2>/dev/null)

    # Check for error in response
    local error=$(echo "$response" | python3 -c "import sys,json; d=json.load(sys.stdin); e=d.get('error',{}); print(e.get('message',''))" 2>/dev/null)
    if [[ -n "$error" ]]; then
      echo "Error: $error"
      return 1
    fi

    echo "$response" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('choices',[{}])[0].get('message',{}).get('content',''))" 2>/dev/null
    return
  fi

  echo "Error: Run 'codex' to login or set OPENAI_API_KEY"
  return 1
}

# Backend: Ollama (local)
_askshell_backend_ollama() {
  local query="$1"
  curl -s http://localhost:11434/api/tags &>/dev/null || { echo "Error: ollama not running (ollama serve)"; return 1; }

  # Escape query for JSON
  local escaped_query=$(echo "$query" | python3 -c "import sys,json; print(json.dumps(sys.stdin.read().strip()))" 2>/dev/null)
  # Remove surrounding quotes from json.dumps output
  escaped_query=${escaped_query:1:-1}

  # Retry up to 3 times for reliability
  local attempt=1
  local max_attempts=3
  local result=""

  while [[ $attempt -le $max_attempts && -z "$result" ]]; do
    local response=$(curl -s http://localhost:11434/api/generate \
      -H "Content-Type: application/json" \
      -d "{
        \"model\": \"${ASKSHELL_OLLAMA_MODEL:-codestral:latest}\",
        \"prompt\": \"You are a shell command generator. Convert the user request to a single shell command for macOS/zsh. Output ONLY the command itself, no explanation, no markdown, no backticks. Request: $escaped_query\",
        \"stream\": false
      }" 2>/dev/null)

    # Extract command from response - handles code blocks and explanations
    result=$(echo "$response" | python3 -c "
import sys,json,re
r = json.load(sys.stdin).get('response','')

# Try to extract from code block first
code_match = re.search(r'\`\`\`(?:sh|bash|zsh|shell)?\n?(.*?)\`\`\`', r, re.DOTALL)
if code_match:
    cmd = code_match.group(1).strip().split('\n')[0]
    print(cmd)
    sys.exit(0)

# Otherwise find first line that looks like a shell command
for line in r.split('\n'):
    line = line.strip().strip('\`')
    # Skip empty lines, comments, and explanatory text
    if not line or line.startswith('#') or line.startswith('//'):
        continue
    # Must start with common command patterns
    if re.match(r'^(git|ls|cd|rm|mv|cp|mkdir|cat|echo|find|grep|sed|awk|curl|wget|npm|pip|brew|sudo|chmod|chown|touch|tar|zip|unzip|ssh|scp|docker|kubectl|python|node|go|make|cmake)', line):
        print(line)
        break
" 2>/dev/null)

    ((attempt++))
  done

  echo "$result"
}

# Backend: Google Gemini
_askshell_backend_gemini() {
  local query="$1"
  [[ -z "$GEMINI_API_KEY" ]] && { echo "Error: GEMINI_API_KEY not set"; return 1; }

  local response=$(curl -s "https://generativelanguage.googleapis.com/v1beta/models/${ASKSHELL_GEMINI_MODEL:-gemini-2.0-flash}:generateContent?key=$GEMINI_API_KEY" \
    -H "Content-Type: application/json" \
    -d "{
      \"contents\": [{
        \"parts\": [{
          \"text\": \"Convert to a shell command for macOS/zsh. Reply with ONLY the command, no explanation, no markdown. Directory: $(pwd). Query: $query\"
        }]
      }]
    }" 2>/dev/null)

  echo "$response" | grep -o '"text": *"[^"]*"' | head -1 | sed 's/"text": *"//;s/"$//' | sed 's/\\n/\n/g'
}

# Backend: OpenRouter
_askshell_backend_openrouter() {
  local query="$1"
  local prompt="Convert to a shell command for macOS/zsh. Reply with ONLY the command, no explanation, no markdown, no backticks. Directory: $(pwd). Query: $query"

  [[ -z "$OPENROUTER_API_KEY" ]] && { echo "Error: OPENROUTER_API_KEY not set"; return 1; }

  local response=$(curl -s https://openrouter.ai/api/v1/chat/completions \
    -H "Content-Type: application/json" \
    -H "Authorization: Bearer $OPENROUTER_API_KEY" \
    -H "HTTP-Referer: https://github.com/jasonkneen/askshell" \
    -H "X-Title: askshell" \
    -d "{
      \"model\": \"${ASKSHELL_OPENROUTER_MODEL:-anthropic/claude-3.5-sonnet}\",
      \"messages\": [{
        \"role\": \"user\",
        \"content\": \"$prompt\"
      }]
    }" 2>/dev/null)

  # Check for error in response
  local error=$(echo "$response" | python3 -c "import sys,json; d=json.load(sys.stdin); e=d.get('error',{}); print(e.get('message',''))" 2>/dev/null)
  if [[ -n "$error" ]]; then
    echo "Error: $error"
    return 1
  fi

  echo "$response" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('choices',[{}])[0].get('message',{}).get('content',''))" 2>/dev/null
}

# Main translation function
_askshell_run() {
  local backend="$ASKSHELL_BACKEND"
  local headless="${ASKSHELL_HEADLESS:-false}"
  local query="$*"

  [[ -z "$query" ]] && { echo "Usage: ask <query>"; return 1; }

  # Check for backend override prefix
  case "$1" in
    claude|copilot|codex|ollama|gemini|openrouter)
      backend="$1"
      shift
      query="$*"
      ;;
  esac

  # Run backend with spinner (suppress job control noise)
  local cmd
  local tmpfile=$(mktemp)

  {
    (
      case "$backend" in
        claude)     _askshell_backend_claude "$query" ;;
        copilot)    _askshell_backend_copilot "$query" ;;
        codex)      _askshell_backend_codex "$query" ;;
        ollama)     _askshell_backend_ollama "$query" ;;
        gemini)     _askshell_backend_gemini "$query" ;;
        openrouter) _askshell_backend_openrouter "$query" ;;
        *)          echo "Unknown backend: $backend" ;;
      esac
    ) > "$tmpfile" 2>&1 &

    local bg_pid=$!
    _askshell_spinner $bg_pid
    wait $bg_pid 2>/dev/null
  } 2>/dev/null

  cmd=$(cat "$tmpfile")
  rm -f "$tmpfile"

  # Clean up command - remove backticks, code fences, carriage returns
  cmd=$(echo "$cmd" | sed 's/^```[a-z]*//;s/```$//' | tr -d '\r\`' | head -1)

  if [[ -z "$cmd" || "$cmd" == "null" ]]; then
    echo "Error: Could not generate command"
    return 1
  fi

  # Check for placeholders like <branch_name>, [branch], your_branch, YOUR_FILE
  local has_placeholder=false
  local highlighted="$cmd"
  local YELLOW=$'\033[33m'
  local RESET=$'\033[0m'

  # Angle bracket placeholders: <branch_name>
  if [[ "$cmd" =~ '<[^>]+>' ]]; then
    has_placeholder=true
    highlighted=$(echo "$highlighted" | sed "s/<\([^>]*\)>/${YELLOW}<\1>${RESET}/g")
  fi

  # Square bracket placeholders: [branch]
  if [[ "$cmd" =~ '\[[^]]+\]' ]]; then
    has_placeholder=true
    highlighted=$(echo "$highlighted" | sed "s/\[\([^]]*\)\]/${YELLOW}[\1]${RESET}/g")
  fi

  # Common placeholder words: your_*, YOUR_*, <name>_name patterns
  if [[ "$cmd" =~ (your_[a-z_]+|YOUR_[A-Z_]+|my_[a-z_]+|MY_[A-Z_]+|branch_name|file_name|path_to) ]]; then
    has_placeholder=true
    highlighted=$(echo "$highlighted" | sed -E "s/(your_[a-z_]+|YOUR_[A-Z_]+|my_[a-z_]+|MY_[A-Z_]+|branch_name|file_name|path_to[a-z_]*)/${YELLOW}\1${RESET}/g")
  fi

  if [[ "$has_placeholder" == "true" ]]; then
    printf "→ %s\n" "$highlighted"
    echo ""
    echo "⚠ Command contains placeholders - edit before running"
    print -z "$cmd"
    return 0
  fi

  # Dangerous commands - never auto-execute
  local is_dangerous=false
  if [[ "$cmd" =~ (--force|--force-with-lease|-f[[:space:]]|rm[[:space:]]+-rf|rm[[:space:]]+-fr|:/:|\>{2}|sudo[[:space:]]+rm) ]]; then
    is_dangerous=true
  fi

  # Question mode - just show the answer, don't execute
  local is_question=false
  if [[ "$query" =~ ^(how|what|why|when|where|which|can|does|is|are|should|would|could)[[:space:]] ]]; then
    is_question=true
  fi

  echo "→ $cmd"

  if [[ "$is_question" == "true" ]]; then
    echo ""
    echo "ℹ Answer to your question (not executed)"
    print -z "$cmd"
    return 0
  fi

  if [[ "$is_dangerous" == "true" ]]; then
    echo ""
    echo "⚠ Dangerous command - confirm before running"
    echo -n "Run? [y/N] "
    read -r confirm
    [[ "$confirm" =~ ^[Yy]$ ]] && eval "$cmd" || echo "Cancelled"
    return 0
  fi

  if [[ "$headless" == "true" ]]; then
    eval "$cmd"
  else
    echo -n "Run? [Y/n/e/c] "
    read -r confirm
    case "$confirm" in
      n|N) return 0 ;;
      e|E) print -z "$cmd" ;;
      c|C) echo -n "$cmd" | pbcopy; echo "Copied" ;;
      *)   eval "$cmd" ;;
    esac
  fi
}

# Initialize
_askshell_init

# Main aliases
alias ask='noglob _askshell_run'
alias 'ask!'='noglob ASKSHELL_HEADLESS=true _askshell_run'
alias '?'='noglob _askshell_run'
alias '!!'='noglob ASKSHELL_HEADLESS=true _askshell_run'

# Backend shortcuts
alias '?claude'='noglob _askshell_run claude'
alias '?copilot'='noglob _askshell_run copilot'
alias '?codex'='noglob _askshell_run codex'
alias '?ollama'='noglob _askshell_run ollama'
alias '?gemini'='noglob _askshell_run gemini'
alias '?openrouter'='noglob _askshell_run openrouter'

# Management command
askshell() {
  case "$1" in
    version|-v|--version)
      echo "askshell v$ASKSHELL_VERSION"
      ;;
    status)
      echo "askshell v$ASKSHELL_VERSION"
      echo "Default: $ASKSHELL_BACKEND"
      echo ""
      [[ -f ~/.codex/auth.json ]] && grep -q "access_token" ~/.codex/auth.json 2>/dev/null && echo "Codex:      ✓ OAuth" || echo "Codex:      ✗"
      [[ -n "$ANTHROPIC_API_KEY" ]] && echo "Claude:     ✓ API key" || echo "Claude:     ✗"
      command -v gh &>/dev/null && gh auth status &>/dev/null && echo "Copilot:    ✓ OAuth" || echo "Copilot:    ✗"
      curl -s http://localhost:11434/api/tags &>/dev/null && echo "Ollama:     ✓ running" || echo "Ollama:     ✗"
      [[ -n "$GEMINI_API_KEY" ]] && echo "Gemini:     ✓ API key" || echo "Gemini:     ✗"
      [[ -n "$OPENROUTER_API_KEY" ]] && echo "OpenRouter: ✓ API key" || echo "OpenRouter: ✗"
      ;;
    config)
      ${EDITOR:-nano} "$ASKSHELL_CONFIG"
      source "$ASKSHELL_CONFIG"
      echo "Config reloaded"
      ;;
    backend)
      if [[ -n "$2" ]]; then
        sed -i '' "s/^ASKSHELL_BACKEND=.*/ASKSHELL_BACKEND=$2/" "$ASKSHELL_CONFIG"
        source "$ASKSHELL_CONFIG"
        echo "Backend: $2"
      else
        echo "Backend: $ASKSHELL_BACKEND"
        echo "Available: claude, copilot, codex, ollama, gemini, openrouter"
      fi
      ;;
    headless)
      if [[ "$2" == "on" ]]; then
        sed -i '' "s/^ASKSHELL_HEADLESS=.*/ASKSHELL_HEADLESS=true/" "$ASKSHELL_CONFIG"
        source "$ASKSHELL_CONFIG"
        echo "Headless: ON"
      elif [[ "$2" == "off" ]]; then
        sed -i '' "s/^ASKSHELL_HEADLESS=.*/ASKSHELL_HEADLESS=false/" "$ASKSHELL_CONFIG"
        source "$ASKSHELL_CONFIG"
        echo "Headless: OFF"
      else
        echo "Headless: $ASKSHELL_HEADLESS"
      fi
      ;;
    *)
      echo "askshell v$ASKSHELL_VERSION - Natural language to shell commands"
      echo ""
      echo "Usage:"
      echo "  ask <query>         Run query (backend: $ASKSHELL_BACKEND)"
      echo "  ask! <query>        Run without confirmation"
      echo "  ?ollama <query>     Force specific backend"
      echo ""
      echo "Commands:"
      echo "  askshell status     Show backend status"
      echo "  askshell backend X  Set default backend"
      echo "  askshell headless   Toggle auto-run"
      echo "  askshell config     Edit config"
      echo "  askshell version    Show version"
      ;;
  esac
}

# Auto-detect natural language on command not found
command_not_found_handler() {
  local cmd="$1"
  shift
  local full_cmd="$cmd $*"

  if [[ "$full_cmd" =~ ^(show|find|list|create|delete|remove|search|get|make|run|start|stop|install|update|how|what|where|which|count|copy|move|rename|open|close|kill|check) ]]; then
    echo "Command not found. Trying AI..."
    _askshell_run "$full_cmd"
    return $?
  fi

  echo "zsh: command not found: $cmd"
  return 127
}
