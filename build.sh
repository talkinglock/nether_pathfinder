#!/bin/bash
(cd rust; cargo build --release)
(cd zig; zig build run)
