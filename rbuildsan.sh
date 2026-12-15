#!/bin/bash
(cd rust; RUSTFLAGS="-Zsanitizer=address" \
cargo +nightly build \
    -Zbuild-std \
    --target x86_64-unknown-linux-gnu)
