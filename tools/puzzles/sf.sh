#!/bin/sh
# UCI wrapper around the Stockfish 18 WASM build (node). Override with SF_PATH.
exec node "${SF_JS:-/tmp/sfpkg/sf.js}" lite-single
