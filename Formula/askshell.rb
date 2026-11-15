class Askshell < Formula
  desc "Natural language to shell commands using AI (Ollama, OpenAI, Claude, etc.)"
  homepage "https://github.com/jasonkneen/askshell"
  url "https://github.com/jasonkneen/askshell/archive/refs/tags/v1.1.0.tar.gz"
  sha256 "UPDATE_SHA256_BEFORE_RELEASE"
  license "MIT"
  version "1.1.0"

  depends_on "curl"

  def install
    # askshell.zsh is a zsh *module* (functions + aliases), not a standalone
    # executable: it must be sourced. Install it into a dedicated libexec dir so
    # the caveats can point at a stable path.
    # Install both: the module reads config.template from its own directory
    # when it creates ~/.config/askshell/config.
    libexec.install "askshell.zsh", "config.template"
  end

  def caveats
    <<~EOS
      askshell is a zsh module. Add this line to your ~/.zshrc:

        source #{opt_libexec}/askshell.zsh

      Then restart your terminal or run:
        source ~/.zshrc

      Quick start:
        askshell status      # Check backend status
        ask list files       # Run a query
        ask! list files      # Run without confirmation
        askshell             # Show help
    EOS
  end

  test do
    output = shell_output("zsh -c 'source #{opt_libexec}/askshell.zsh && askshell version'")
    assert_match "askshell v1.1.0", output
  end
end
