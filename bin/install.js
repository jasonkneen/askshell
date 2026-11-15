#!/usr/bin/env node

const fs = require('fs')
const path = require('path')
const os = require('os')

const HOME = os.homedir()
const INSTALL_DIR = path.join(HOME, '.askshell')
const CONFIG_DIR = path.join(HOME, '.config', 'askshell')
const ZSHRC = path.join(HOME, '.zshrc')
const SOURCE_LINE = '[[ -f ~/.askshell/askshell.zsh ]] && source ~/.askshell/askshell.zsh'

console.log('Installing askshell...')

// Create install directory
if (!fs.existsSync(INSTALL_DIR)) {
  fs.mkdirSync(INSTALL_DIR, { recursive: true })
}

// Copy askshell.zsh to install directory
const sourceFile = path.join(__dirname, '..', 'askshell.zsh')
const destFile = path.join(INSTALL_DIR, 'askshell.zsh')

try {
  fs.copyFileSync(sourceFile, destFile)
  console.log('Copied askshell.zsh to ~/.askshell/')
} catch (err) {
  console.error('Error copying askshell.zsh:', err.message)
  process.exit(1)
}

// Keep config.template beside the module: _askshell_init reads it from there
const templateSrc = path.join(__dirname, '..', 'config.template')
if (fs.existsSync(templateSrc)) {
  fs.copyFileSync(templateSrc, path.join(INSTALL_DIR, 'config.template'))
}

// Create config directory
if (!fs.existsSync(CONFIG_DIR)) {
  fs.mkdirSync(CONFIG_DIR, { recursive: true })
}

// Create default config if missing
const configFile = path.join(CONFIG_DIR, 'config')
if (!fs.existsSync(configFile)) {
  const templatePath = path.join(__dirname, '..', 'config.template')
  const defaultConfig = fs.existsSync(templatePath)
    ? fs.readFileSync(templatePath, 'utf8')
    : '# askshell Configuration\nASKSHELL_BACKEND=ollama\nASKSHELL_HEADLESS=false\n'
  fs.writeFileSync(configFile, defaultConfig)
  console.log('Created default config at ~/.config/askshell/config')
}

// Add to .zshrc if not already present
if (fs.existsSync(ZSHRC)) {
  const zshrcContent = fs.readFileSync(ZSHRC, 'utf8')
  if (!zshrcContent.includes('askshell.zsh')) {
    fs.appendFileSync(ZSHRC, `\n# askshell - Natural language to shell commands\n${SOURCE_LINE}\n`)
    console.log('Added askshell to ~/.zshrc')
  } else {
    console.log('askshell already in ~/.zshrc')
  }
} else {
  fs.writeFileSync(ZSHRC, `# askshell - Natural language to shell commands\n${SOURCE_LINE}\n`)
  console.log('Created ~/.zshrc with askshell')
}

console.log('')
console.log('\x1b[32m%s\x1b[0m', 'askshell installed successfully!')
console.log('')
console.log('Restart your terminal or run: source ~/.zshrc')
console.log('')
console.log('Quick start:')
console.log('  ask list files       # Natural language query')
console.log('  askshell status      # Check backend status')
console.log('  askshell             # Show help')
console.log('')
console.log('For local AI (recommended):')
console.log('  brew install ollama')
console.log('  ollama serve')
console.log('  ollama pull codestral')
