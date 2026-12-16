#!/bin/sh
# Production build, used by Cloudflare Pages (build command: ./build.sh, output dir: public).
# The blog lives under /brainstorm, so the site is generated into public/brainstorm/.
set -eu

ZOLA_VERSION=0.23.6

if ! command -v zola >/dev/null || [ "$(zola --version)" != "zola $ZOLA_VERSION" ]; then
    bin=$(mktemp -d)
    curl -sSL "https://github.com/getzola/zola/releases/download/v$ZOLA_VERSION/zola-v$ZOLA_VERSION-x86_64-unknown-linux-musl.tar.gz" | tar xz -C "$bin"
    PATH="$bin:$PATH"
fi

rm -rf public
zola build --output-dir public/brainstorm
echo "/ /brainstorm/ 301" > public/_redirects
