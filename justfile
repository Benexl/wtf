# SPDX-FileCopyrightText: 30th November, 2026 Benexl and Contributors
# SPDX-License-Identifier: GPL-3.0-or-later
run *ARGS:
    zig build run -- {{ ARGS }}

build:
    zig build

build-release:
    zig build -Doptimize=ReleaseFast

build-small:
    zig build -Doptimize=ReleaseSmall

build-safe:
    zig build -Doptimize=ReleaseSafe

check:
    zig build check

check-watch:
    zig build check --watch -fincremental --error-style minimal_clear

test:
    zig build test

test-watch:
    zig build test --watch -fincremental --error-style minimal_clear

debug:
    @just build
    gdb ./zig-out/bin/wtf -ex 'break main.main' -ex 'run'

debug-kitty:
    @just build
    kitty @ launch --type=overlay gdb ./zig-out/bin/wtf -ex 'break main.main' -ex 'run'

license *ARGS:
    zig build license -- {{ ARGS }}

license-check:
    zig build license -- --check

license-apply:
    zig build license -- --apply

clean:
    rm -rf ./zig-out
    rm -rf ./zig-pkg
    rm -rf ./.zig-cache
