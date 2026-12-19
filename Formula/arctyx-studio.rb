class ArctyxStudio < Formula
  desc "IDE for editing, building, running, and debugging Arctyx programs"
  homepage "https://github.com/Karutoh/ArctyxStudio"
  version "1.0.0"
  license "Apache-2.0"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/Karutoh/ArctyxStudio/releases/download/v1.0.0/arctyx-studio-macos-arm64.tar.gz"
      sha256 "4624e24b11c4745fd7b33e1f136b3e13f4f28d61b2b407a601fd424dc975d242"
    end
    on_intel do
      url "https://github.com/Karutoh/ArctyxStudio/releases/download/v1.0.0/arctyx-studio-macos-x64.tar.gz"
      sha256 "6fa2fc19b803fb3d9d0b219199f56ac1d346901467924b4d4c18b22e1c9c16a3"
    end
  end

  on_linux do
    depends_on "wayland"
    depends_on "libxkbcommon"

    on_arm do
      url "https://github.com/Karutoh/ArctyxStudio/releases/download/v1.0.0/arctyx-studio-linux-aarch64.tar.gz"
      sha256 "c02741c78c88c146fa835dddaf2c4535ed8ff0516b9698439551cc297831fb02"
    end
    on_intel do
      url "https://github.com/Karutoh/ArctyxStudio/releases/download/v1.0.0/arctyx-studio-linux-x64.tar.gz"
      sha256 "19801bbbdab64bd3f46da337b45561e6682291d1577cc54e4712c08bf62f6444"
    end
  end

  def install
    cd "arctyx-studio" if File.directory?("arctyx-studio") && !File.exist?("ArctyxStudio")
    libexec.install Dir["*"]
    (bin/"arctyx-studio").write <<~SH
      #!/bin/bash
      set -euo pipefail
      root="#{opt_libexec}"
      export ARCTYX_TOOLS="$root/toolchain/ArctyxTools"
      export ARCTYX_HEAP="$root/toolchain/std/Heap"
      if [[ "$(uname -s)" == "Darwin" ]]; then
        export DYLD_LIBRARY_PATH="$root/lib${DYLD_LIBRARY_PATH:+:$DYLD_LIBRARY_PATH}"
      fi
      exec "$root/ArctyxStudio" "$@"
    SH
  end

  def caveats
    <<~EOS
      Launch Studio with:
        arctyx-studio
      Linux needs a Wayland compositor. The packaged Arctyx toolchain lives in:
        #{opt_libexec}/toolchain
    EOS
  end

  test do
    assert_predicate libexec/"ArctyxStudio", :executable?
    assert_predicate libexec/"toolchain/ArctyxTools", :executable?
    assert_path_exists libexec/"toolchain/std/Heap_X64_Linux.arc"
  end
end
