class Openoctopus < Formula
  desc "Realm-native personal life assistant Agent system"
  homepage "https://openoctopus.club"
  url "https://github.com/open-octopus/openoctopus/releases/download/v2026.3.10/openoctopus-2026.3.10.tar.gz"
  # Updated automatically by .github/workflows/update-formula.yml on release
  sha256 "PLACEHOLDER_SHA256"
  license "MIT"
  version "2026.3.10"

  depends_on "node@22"

  def install
    # The tarball contains the full monorepo with pre-built dist/ directories:
    #   package.json (root)
    #   packages/shared/dist/
    #   packages/storage/dist/
    #   packages/core/dist/
    #   packages/summon/dist/
    #   packages/channels/dist/
    #   packages/ink/dist/          -> gateway entry: dist/openoctopus.mjs
    #   packages/tentacle/dist/     -> CLI entry: dist/cli.mjs
    #   packages/realmhub/dist/
    #   packages/dashboard/dist/

    # Install the entire application tree into libexec
    libexec.install Dir["*"]

    # Install production dependencies with pnpm
    cd libexec do
      # Use corepack to enable pnpm (bundled with Node.js 22)
      system "corepack", "enable", "pnpm"
      system "corepack", "pnpm", "install", "--prod", "--frozen-lockfile"
    end

    # Get the node binary path from the dependency
    node = Formula["node@22"].opt_bin/"node"

    # Create the `tentacle` CLI launcher
    (bin/"tentacle").write <<~SHELL
      #!/bin/bash
      exec "#{node}" "#{libexec}/packages/tentacle/dist/cli.mjs" "$@"
    SHELL

    # Create the `ink` gateway launcher
    (bin/"ink").write <<~SHELL
      #!/bin/bash
      exec "#{node}" "#{libexec}/dist/openoctopus.mjs" "$@"
    SHELL
  end

  def post_install
    # Create default config directory if it doesn't exist
    config_dir = Pathname.new(Dir.home)/".openoctopus"
    config_dir.mkpath unless config_dir.exist?
  end

  service do
    run [opt_bin/"ink"]
    keep_alive true
    log_path var/"log/openoctopus.log"
    error_log_path var/"log/openoctopus.log"
    environment_variables PATH: "#{HOMEBREW_PREFIX}/opt/node@22/bin:#{HOMEBREW_PREFIX}/bin:/usr/bin:/bin:/usr/sbin:/sbin"
    working_dir HOMEBREW_PREFIX
  end

  def caveats
    <<~EOS
      OpenOctopus gateway (ink) listens on:
        - WebSocket RPC: port 19789
        - HTTP REST:     port 19790

      To start the gateway as a background service:
        brew services start openoctopus

      To initialize your configuration:
        tentacle config init

      Configuration is stored in:
        ~/.openoctopus/config.json5

      Set your LLM provider API key:
        export ANTHROPIC_API_KEY=sk-ant-...
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/tentacle --version")
  end
end
