#!/bin/bash

LIB_NAME="painty_utils"
DST_DIR="../bin"
BUILD_WIN="n"

# If no flag is passed, ask the user
if [[ "$1" != "--windows" && "$1" != "-w" ]]; then
    read -p "Build for Windows too? [y/N]: " BUILD_WIN
else
    BUILD_WIN="y"
fi

mkdir -p "$DST_DIR"

# 1. Build Linux
echo "Building for Linux..."
cargo build --release
cp target/release/lib${LIB_NAME}.so "$DST_DIR/" 2>/dev/null

# 2. Build Windows
if [[ "$BUILD_WIN" =~ ^[Yy]$ ]]; then
    echo "Building for Windows..."
    cargo build --release --target x86_64-pc-windows-gnu

    # This finds the dll whether it's named 'libpainty_utils.dll' or 'painty_utils.dll'
    find target/x86_64-pc-windows-gnu/release/ -maxdepth 1 -name "*${LIB_NAME}.dll" -exec cp {} "$DST_DIR/" \;

    echo "Windows build added to $DST_DIR"
fi

echo "Done."
