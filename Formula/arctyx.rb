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
      sha256 "d2feb740bf1324b614ba465f61e47ba90727582ea87f80ad8573e58c13546605"
    end
    on_intel do
      url "https://github.com/Karutoh/Arctyx/releases/download/v1.0.0/arctyx-macos-x64.tar.gz"
      sha256 "7237e1f20b25e3fe701a487a5fa2d3ed66e8f01d117f8ab2b01b3706a1c8cd1d"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/Karutoh/Arctyx/releases/download/v1.0.0/arctyx-linux-aarch64.tar.gz"
      sha256 "2d3925d4bcce2b74cd807ee48083f2ac8c0453e81760f4ee92a615916ef489cf"
    end
    on_intel do
      url "https://github.com/Karutoh/Arctyx/releases/download/v1.0.0/arctyx-linux-x64.tar.gz"
      sha256 "6c1b2d7d73cb686ac602f1d214cee7bedfb681d78bb9114c0bb3f277815a82be"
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
