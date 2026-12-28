#!/usr/bin/env bash
#
# Before the release is built (deploy.yml runs it after `mix compile`, before
# `mix assets.deploy`): the Tailwind and esbuild binaries, fetched with curl.
#
# Why not let `mix assets.deploy` fetch them: the tailwind package downloads
# with Erlang's :httpc and allows a certificate chain of depth 2; since
# 2026-12-28 github.com's chain needs one more on the GitHub runners
# ({bad_cert, max_path_length_reached}). curl uses the system's OpenSSL and
# CA store. The binaries go exactly where the packages look for them
# (`Tailwind.bin_path/0`, `Esbuild.bin_path/0`), so they don't download.
#
# Versions, targets and paths are the packages', read from config/config.exs
# (not runtime.exs: no secrets needed). Idempotent: what's there stays.
set -euo pipefail

cd "$(dirname "$0")/.."

read -r tw_version tw_target tw_bin es_version es_bin < <(
  elixir -e '
    Mix.start()
    Mix.env(String.to_atom(System.get_env("MIX_ENV", "prod")))
    Code.compile_file("mix.exs")
    Mix.Task.run("loadconfig")
    Mix.Task.run("loadpaths", ["--no-compile", "--no-deps-check"])

    IO.puts(Enum.join([
      Tailwind.configured_version(), Tailwind.configured_target(), Tailwind.bin_path(),
      Esbuild.configured_version(), Esbuild.bin_path()
    ], " "))
  '
)

fetch() { curl -fsSL --retry 3 -o "$1" "$2"; }

if [ ! -x "$tw_bin" ]; then
  echo "==> Tailwind $tw_version ($tw_target)"
  mkdir -p "$(dirname "$tw_bin")"
  fetch "$tw_bin" "https://github.com/tailwindlabs/tailwindcss/releases/download/v$tw_version/tailwindcss-$tw_target"
  chmod +x "$tw_bin"
fi

if [ ! -x "$es_bin" ]; then
  es_target=$(basename "$es_bin")
  es_target=${es_target#esbuild-}
  echo "==> esbuild $es_version ($es_target)"
  tmp=$(mktemp -d)
  fetch "$tmp/esbuild.tgz" "https://registry.npmjs.org/@esbuild/$es_target/-/$es_target-$es_version.tgz"
  tar -xzf "$tmp/esbuild.tgz" -C "$tmp" package/bin/esbuild
  mkdir -p "$(dirname "$es_bin")"
  mv "$tmp/package/bin/esbuild" "$es_bin"
  chmod +x "$es_bin"
  rm -rf "$tmp"
fi
