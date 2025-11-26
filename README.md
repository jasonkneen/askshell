# askshell

Natural language to shell commands. Runs locally with Ollama or via cloud APIs.

```bash
ask find files larger than 100mb
ask show disk usage
ask kill process on port 3000
```

## Install

**One-liner:**
```bash
curl -fsSL https://raw.githubusercontent.com/jkneen/askshell/main/install-remote.sh | bash
```

**Homebrew:**
```bash
brew tap jkneen/askshell
brew install askshell
```

**Manual:**
```bash
git clone https://github.com/jkneen/askshell ~/.askshell
echo 'source ~/.askshell/askshell.zsh' >> ~/.zshrc
source ~/.zshrc
```

## Usage

```bash
ask find files larger than 100mb
ask show disk usage by folder
ask kill process on port 3000
ask compress this folder to zip
```

Commands run automatically in headless mode (default). To require confirmation:
```bash
askshell headless off
```

## Backends

| Backend | Command | Auth | Notes |
|---------|---------|------|-------|
| Ollama | `?ollama` | None | Local, free, private (default) |
| Codex | `?codex` | OAuth | Uses `~/.codex/auth.json` |
| Copilot | `?copilot` | OAuth | Via `gh auth` |
| Claude | `?claude` | API key | `ANTHROPIC_API_KEY` |
| Gemini | `?gemini` | API key | `GEMINI_API_KEY` |

## Commands

```bash
# Query with default backend
ask <query>
? <query>

# Headless mode (no confirmation)
ask! <query>
!! <query>

# Force specific backend
?ollama <query>
?codex <query>
?copilot <query>
?claude <query>
?gemini <query>

# Management
askshell              # Show help
askshell status       # Show backend status
askshell backend X    # Set default backend
askshell headless on  # Auto-run commands
askshell headless off # Require confirmation
askshell config       # Edit config file
```

## Configuration

Config file: `~/.config/askshell/config`

```bash
ASKSHELL_BACKEND=ollama
ASKSHELL_HEADLESS=true
ASKSHELL_OLLAMA_MODEL=codestral:latest
ASKSHELL_GEMINI_MODEL=gemini-2.0-flash
```

## Setup Backends

**Ollama (recommended - local, free):**
```bash
brew install ollama
ollama serve
ollama pull codestral
askshell backend ollama
```

**OpenAI Codex (OAuth):**
```bash
npm install -g @openai/codex
codex  # Login via browser
askshell backend codex
```

**GitHub Copilot:**
```bash
gh auth login
gh extension install github/gh-copilot
askshell backend copilot
```

**Claude/Gemini (API keys):**
Add to `~/.env`:
```bash
ANTHROPIC_API_KEY=sk-ant-...
GEMINI_API_KEY=...
```

## Testing

```bash
cd ~/dotfiles
./test.sh
```

## License

MIT License - see LICENSE file
