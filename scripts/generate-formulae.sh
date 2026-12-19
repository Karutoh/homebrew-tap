#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

sha_of() {
	local file=$1
	if command -v sha256sum >/dev/null 2>&1; then
		sha256sum "$file" | awk '{print $1}'
	else
		shasum -a 256 "$file" | awk '{print $1}'
	fi
}

latest_tag() {
	local repo=$1
	gh release view -R "$repo" --json tagName --jq .tagName
}

download_unix() {
	local repo=$1
	local dest=$2
	shift 2
	mkdir -p "$dest"
	gh release download -R "$repo" --dir "$dest" "$@"
}

arctyx_tag=$(latest_tag Karutoh/Arctyx)
studio_tag=$(latest_tag Karutoh/ArctyxStudio)
arctyx_version=${arctyx_tag#v}
studio_version=${studio_tag#v}

download_unix Karutoh/Arctyx "$work/arctyx" \
	-p arctyx-linux-x64.tar.gz \
	-p arctyx-linux-aarch64.tar.gz \
	-p arctyx-macos-arm64.tar.gz \
	-p arctyx-macos-x64.tar.gz

download_unix Karutoh/ArctyxStudio "$work/studio" \
	-p arctyx-studio-linux-x64.tar.gz \
	-p arctyx-studio-linux-aarch64.tar.gz \
	-p arctyx-studio-macos-arm64.tar.gz \
	-p arctyx-studio-macos-x64.tar.gz

arctyx_linux_x64=$(sha_of "$work/arctyx/arctyx-linux-x64.tar.gz")
arctyx_linux_arm=$(sha_of "$work/arctyx/arctyx-linux-aarch64.tar.gz")
arctyx_macos_arm=$(sha_of "$work/arctyx/arctyx-macos-arm64.tar.gz")
arctyx_macos_x64=$(sha_of "$work/arctyx/arctyx-macos-x64.tar.gz")
studio_linux_x64=$(sha_of "$work/studio/arctyx-studio-linux-x64.tar.gz")
studio_linux_arm=$(sha_of "$work/studio/arctyx-studio-linux-aarch64.tar.gz")
studio_macos_arm=$(sha_of "$work/studio/arctyx-studio-macos-arm64.tar.gz")
studio_macos_x64=$(sha_of "$work/studio/arctyx-studio-macos-x64.tar.gz")

cat > "$root/Formula/arctyx.rb" <<EOF
class Arctyx < Formula
  desc "Compiler and linker for the Arctyx language"
  homepage "https://github.com/Karutoh/Arctyx"
  version "$arctyx_version"
  license "GPL-3.0-only"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/Karutoh/Arctyx/releases/download/$arctyx_tag/arctyx-macos-arm64.tar.gz"
      sha256 "$arctyx_macos_arm"
    end
    on_intel do
      url "https://github.com/Karutoh/Arctyx/releases/download/$arctyx_tag/arctyx-macos-x64.tar.gz"
      sha256 "$arctyx_macos_x64"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/Karutoh/Arctyx/releases/download/$arctyx_tag/arctyx-linux-aarch64.tar.gz"
      sha256 "$arctyx_linux_arm"
    end
    on_intel do
      url "https://github.com/Karutoh/Arctyx/releases/download/$arctyx_tag/arctyx-linux-x64.tar.gz"
      sha256 "$arctyx_linux_x64"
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
      for arg in "\$@"; do
        if [[ "\$arg" == "--heap" ]]; then
          has_heap=1
        fi
      done
      if [[ "\$has_heap" -eq 0 ]]; then
        exec "\$root/ArctyxTools" --heap "\$root/std/Heap" "\$@"
      fi
      exec "\$root/ArctyxTools" "\$@"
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
EOF

cat > "$root/Formula/arctyx-studio.rb" <<EOF
class ArctyxStudio < Formula
  desc "IDE for editing, building, running, and debugging Arctyx programs"
  homepage "https://github.com/Karutoh/ArctyxStudio"
  version "$studio_version"
  license "Apache-2.0"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/Karutoh/ArctyxStudio/releases/download/$studio_tag/arctyx-studio-macos-arm64.tar.gz"
      sha256 "$studio_macos_arm"
    end
    on_intel do
      url "https://github.com/Karutoh/ArctyxStudio/releases/download/$studio_tag/arctyx-studio-macos-x64.tar.gz"
      sha256 "$studio_macos_x64"
    end
  end

  on_linux do
    depends_on "wayland"
    depends_on "libxkbcommon"

    on_arm do
      url "https://github.com/Karutoh/ArctyxStudio/releases/download/$studio_tag/arctyx-studio-linux-aarch64.tar.gz"
      sha256 "$studio_linux_arm"
    end
    on_intel do
      url "https://github.com/Karutoh/ArctyxStudio/releases/download/$studio_tag/arctyx-studio-linux-x64.tar.gz"
      sha256 "$studio_linux_x64"
    end
  end

  def install
    cd "arctyx-studio" if File.directory?("arctyx-studio") && !File.exist?("ArctyxStudio")
    libexec.install Dir["*"]
    (bin/"arctyx-studio").write <<~SH
      #!/bin/bash
      set -euo pipefail
      root="#{opt_libexec}"
      export ARCTYX_TOOLS="\$root/toolchain/ArctyxTools"
      export ARCTYX_HEAP="\$root/toolchain/std/Heap"
      if [[ "\$(uname -s)" == "Darwin" ]]; then
        export DYLD_LIBRARY_PATH="\$root/lib\${DYLD_LIBRARY_PATH:+:\$DYLD_LIBRARY_PATH}"
      fi
      exec "\$root/ArctyxStudio" "\$@"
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
EOF

chmod +x "$root/Formula/arctyx.rb" "$root/Formula/arctyx-studio.rb" || true
echo "Wrote Formula/arctyx.rb for $arctyx_tag"
echo "Wrote Formula/arctyx-studio.rb for $studio_tag"
