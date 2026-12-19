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

studio_tag=$(latest_tag Karutoh/ArctyxStudio)
studio_version=${studio_tag#v}

download_unix Karutoh/ArctyxStudio "$work/studio" \
	-p arctyx-studio-linux-x64.tar.gz \
	-p arctyx-studio-linux-aarch64.tar.gz \
	-p arctyx-studio-macos-arm64.tar.gz \
	-p arctyx-studio-macos-x64.tar.gz

studio_linux_x64=$(sha_of "$work/studio/arctyx-studio-linux-x64.tar.gz")
studio_linux_arm=$(sha_of "$work/studio/arctyx-studio-linux-aarch64.tar.gz")
studio_macos_arm=$(sha_of "$work/studio/arctyx-studio-macos-arm64.tar.gz")
studio_macos_x64=$(sha_of "$work/studio/arctyx-studio-macos-x64.tar.gz")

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

echo "Wrote Formula/arctyx-studio.rb for $studio_tag"
