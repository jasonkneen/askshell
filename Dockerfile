# askshell test environment
FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# Install dependencies
RUN apt-get update && apt-get install -y \
    curl \
    git \
    zsh \
    python3 \
    && rm -rf /var/lib/apt/lists/*

# Set zsh as default shell
RUN chsh -s /bin/zsh

# Create test user
RUN useradd -m -s /bin/zsh testuser
USER testuser
WORKDIR /home/testuser

# Copy test script and main module (for local fallback testing)
COPY --chown=testuser:testuser docker-test.sh /home/testuser/
COPY --chown=testuser:testuser askshell.zsh /home/testuser/

CMD ["/bin/zsh", "/home/testuser/docker-test.sh"]
