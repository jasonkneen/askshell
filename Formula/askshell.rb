class Askshell < Formula
  desc "Natural language to shell commands using AI (Ollama, OpenAI, Claude, etc.)"
  homepage "https://github.com/jasonkneen/askshell"
  url "https://github.com/jasonkneen/askshell/archive/refs/tags/v1.0.0.tar.gz"
  sha256 "6f9ca4edd290c76ab3c286fbd3c1c0fd1970027229697bd3ef197aa6eeb1eba0"
  license "MIT"
  version "1.0.0"

  depends_on "curl"

  def install
    # Install the main script
    bin.install "askshell.zsh" => "askshell"

    # Install zsh completions
    zsh_completion.install "completions/_askshell" if File.exist?("completions/_askshell")
  end

  def caveats
    <<~EOS
      To activate askshell, add this to your ~/.zshrc:

        source #{HOMEBREW_PREFIX}/bin/askshell

      Then restart your terminal or run:
        source ~/.zshrc

      Quick start:
        askshell status      # Check backend status
        ask list files       # Run a query
        askshell             # Show help
    EOS
  end

  test do
    assert_match "askshell", shell_output("source #{bin}/askshell && askshell 2>&1")
  end
end
