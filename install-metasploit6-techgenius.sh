#!/data/data/com.termux/files/usr/bin/bash

set -Eeuo pipefail

CHANNEL_NAME="TechGenius"
MSF_DIR=""
export DEBIAN_FRONTEND=noninteractive
export NOKOGIRI_USE_SYSTEM_LIBRARIES=true
export BUNDLE_BUILD__NOKOGIRI=""

center_text() {
  local text="$1"
  local termwidth
  termwidth="$(stty size 2>/dev/null | awk '{print $2}')"
  termwidth="${termwidth:-80}"
  printf "%*s\n" $(( (${#text} + termwidth) / 2 )) "$text"
}

section() {
  echo
  printf "\033[1;36m"
  center_text "== $1 =="
  printf "\033[0m"
}

banner() {
  clear
  printf "\033[1;34m"
  center_text "+-+-+-+-+-+-+-+-+-+-+-+"
  center_text "|T|e|c|h|G|e|n|i|u|s|"
  center_text "+-+-+-+-+-+-+-+-+-+-+-+"
  center_text "Metasploit 6 para Termux"
  printf "\033[0m\n"
}

die() {
  printf "\033[1;31mError:\033[0m %s\n" "$*" >&2
  exit 1
}

need_termux() {
  [ -n "${PREFIX:-}" ] || die "Este script debe ejecutarse dentro de Termux."
  [ -d "$PREFIX" ] || die "PREFIX no existe: $PREFIX"
  MSF_DIR="${PREFIX}/opt/metasploit-framework"
  BUNDLE_BUILD__NOKOGIRI="--use-system-libraries --with-xml2-include=${PREFIX}/include/libxml2 --with-xml2-lib=${PREFIX}/lib --with-xslt-include=${PREFIX}/include --with-xslt-lib=${PREFIX}/lib --with-cflags=-Wno-implicit-function-declaration -Wno-deprecated-declarations -Wno-incompatible-function-pointer-types"
  export BUNDLE_BUILD__NOKOGIRI
}

install_dependencies() {
  section "Actualizando Termux"
  pkg update -y
  pkg upgrade -y -o Dpkg::Options::="--force-confnew"

  section "Instalando dependencias"
  pkg install -y \
    apr apr-util autoconf bison binutils clang coreutils curl findutils git \
    gumbo-parser libffi libgmp libgrpc libiconv libpcap libsqlite libtool libxml2 libxslt \
    make ncurses ncurses-utils openssl pkg-config postgresql python readline \
    ruby tar termux-elf-cleaner termux-tools unzip wget xz-utils zip \
    -o Dpkg::Options::="--force-confnew"

  python3 -m pip install --upgrade pip requests
}

prepare_metasploit_tree() {
  section "Preparando carpeta de Metasploit"
  mkdir -p "${PREFIX}/opt"

  if [ -d "$MSF_DIR" ]; then
    rm -rf "$MSF_DIR"
  fi

  section "Descargando Metasploit Framework"
  git clone https://github.com/rapid7/metasploit-framework.git --depth=1 "$MSF_DIR"
}

detect_nokogiri_version() {
  ruby -e '
    lock = File.read("Gemfile.lock")
    match = lock.match(/^\s{4}nokogiri \(([^)]+)\)/)
    abort "No pude detectar la version de nokogiri en Gemfile.lock" unless match
    puts match[1].split("-").first
  '
}

install_nokogiri_normal() {
  local nokogiri_version="$1"

  gem install nokogiri -v "$nokogiri_version" --platform=ruby --no-document -- \
    --use-system-libraries \
    --with-xml2-include="${PREFIX}/include/libxml2" \
    --with-xml2-lib="${PREFIX}/lib" \
    --with-xslt-include="${PREFIX}/include" \
    --with-xslt-lib="${PREFIX}/lib" \
    --with-cflags="-Wno-implicit-function-declaration -Wno-deprecated-declarations -Wno-incompatible-function-pointer-types"
}

install_nokogiri_gumbo_fallback() {
  local nokogiri_version="$1"
  local ruby_api gem_root ext_dir gumbo_header gumbo_include

  ruby_api="$(ruby -rrbconfig -e 'print RbConfig::CONFIG["ruby_version"]')"
  gem_root="${PREFIX}/lib/ruby/gems/${ruby_api}/gems/nokogiri-${nokogiri_version}"
  ext_dir="${gem_root}/ext/nokogiri"

  [ -d "$ext_dir" ] || die "No encontre el directorio de build de Nokogiri: $ext_dir"

  gumbo_header="$(find "$ext_dir/ports" -type f -name nokogiri_gumbo.h -print -quit 2>/dev/null || true)"
  [ -n "$gumbo_header" ] || die "No encontre nokogiri_gumbo.h dentro de $ext_dir/ports"
  cp "$gumbo_header" "${PREFIX}/include/nokogiri_gumbo.h"
  gumbo_include="${PREFIX}/include"

  section "Reintentando Nokogiri con header Gumbo"
  cd "$MSF_DIR"

  CPPFLAGS="-I${gumbo_include} ${CPPFLAGS:-}" \
  gem install nokogiri -v "$nokogiri_version" --platform=ruby --no-document -- \
    --use-system-libraries \
    --with-xml2-include="${PREFIX}/include/libxml2" \
    --with-xml2-lib="${PREFIX}/lib" \
    --with-xslt-include="${PREFIX}/include" \
    --with-xslt-lib="${PREFIX}/lib" \
    --with-cflags="-Wno-implicit-function-declaration -Wno-deprecated-declarations -Wno-incompatible-function-pointer-types"

  ruby -e 'require "nokogiri"; puts "Nokogiri OK: #{Nokogiri::VERSION}"'
}

install_ruby_gems() {
  section "Instalando gems de Ruby"
  cd "$MSF_DIR"

  gem update --system --no-document || true
  gem install bundler --no-document

  local nokogiri_version
  nokogiri_version="$(detect_nokogiri_version)"
  section "Instalando Nokogiri ${nokogiri_version}"

  gem uninstall nokogiri -aIx || true
  install_nokogiri_normal "$nokogiri_version" || install_nokogiri_gumbo_fallback "$nokogiri_version"

  section "Instalando bundle de Metasploit"
  bundle config set build.nokogiri "$BUNDLE_BUILD__NOKOGIRI"
  bundle config set force_ruby_platform true
  bundle install -j"$(nproc 2>/dev/null || echo 2)" --retry=3
}

apply_termux_fixes() {
  section "Aplicando ajustes de Termux"
  cd "$MSF_DIR"

  if grep -q "raise unless ActionView::VERSION::STRING ==" config/application.rb 2>/dev/null; then
    sed -i 's/raise unless ActionView::VERSION::STRING == .*$/# Version check disabled for Termux compatibility/' config/application.rb
  fi

  find "${PREFIX}/lib/ruby/gems" -path "*/gems/pg-*/lib/pg_ext.so" -print0 2>/dev/null |
    xargs -0 -r termux-elf-cleaner || true
}

link_commands() {
  section "Creando comandos"
  ln -sf "$MSF_DIR/msfconsole" "${PREFIX}/bin/msfconsole"
  ln -sf "$MSF_DIR/msfvenom" "${PREFIX}/bin/msfvenom"
  ln -sf "$MSF_DIR/msfrpcd" "${PREFIX}/bin/msfrpcd"
}

main() {
  banner
  need_termux
  install_dependencies
  prepare_metasploit_tree
  install_ruby_gems
  apply_termux_fixes
  link_commands

  printf "\033[1;32m\n"
  center_text "Instalacion completada por ${CHANNEL_NAME}"
  printf "\033[0m"
  echo
  echo "Inicia Metasploit con: msfconsole"
}

main "$@"
