#!/bin/bash
# Export for the web and make the playable page in build/page
cd "$(dirname "$0")/../.."; mkdir -p build/web; godot --headless --path . --export-release Web build/web/index.html 2>&1 | grep -E "ERROR" ; rm -rf build/page; mkdir -p build/page
cp build/web/index.js build/web/index.pck build/web/index.audio.worklet.js build/page/; gzip -9 -c build/web/index.wasm > build/page/engine.bin
sed "s/__PCK__/$(stat -c%s build/web/index.pck)/; s/__WASM__/$(stat -c%s build/web/index.wasm)/" tools/web/page.html > build/page/index.html; ls -la build/page
