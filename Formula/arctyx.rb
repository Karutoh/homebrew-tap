class Arctyx < Formula
  desc "Compiler and linker for the Arctyx language"
  homepage "https://github.com/Karutoh/Arctyx"
  version "1.0.0"
  license "GPL-3.0-only"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/Karutoh/Arctyx/releases/download/v1.0.0/arctyx-macos-arm64.tar.gz"
      sha256 "d08c4ecc1cbff3cc38396bbd1396ef85a114ca2e98f2d018254b1dc0fcba5c87"
    end
    on_intel do
      url "https://github.com/Karutoh/Arctyx/releases/download/v1.0.0/arctyx-macos-x64.tar.gz"
      sha256 "20e598d8c618a2a05605c5bff771876c8c208090ff39a4ab26db6d3ac48efe50"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/Karutoh/Arctyx/releases/download/v1.0.0/arctyx-linux-aarch64.tar.gz"
      sha256 "b6c15622cae58940bae3858ec14dd2064f56002ad6544124386bd0ede4938de4"
    end
    on_intel do
      url "https://github.com/Karutoh/Arctyx/releases/download/v1.0.0/arctyx-linux-x64.tar.gz"
      sha256 "f8073a66c35b659ebd9014cb9aa8a04a8bafb26ce8fd8485f40d20c9763876c4"
    end
  end

  def install
    cd "arctyx" if File.directory?("arctyx") && !File.exist?("ArctyxTools")
    libexec.install Dir["*"]
    (bin/"ArctyxTools").write <<~SH
      #!/bin/bash
      set -euo pipefail
      root="#{opt_libexec}"
      has_heap=0
      for arg in "$@"; do
        if [[ "$arg" == "--heap" ]]; then
          has_heap=1
        fi
      done
      if [[ "$has_heap" -eq 0 ]]; then
        exec "$root/ArctyxTools" --heap "$root/std/Heap" "$@"
      fi
      exec "$root/ArctyxTools" "$@"
    SH
  end

  def caveats
    <<~EOS
      Plugins and the heap unit stay in:
        #{opt_libexec}
      If --heap is omitted, ArctyxTools uses:
        #{opt_libexec}/std/Heap
    EOS
  end

  test do
    (testpath/"ok.arc").write <<~ARC
      UInt_8 Main(const Char_8 *args)
      {
        Return 0
      }
    ARC
    system bin/"ArctyxTools", testpath/"ok.arc", testpath/"ok"
    system testpath/"ok"
  end
end
