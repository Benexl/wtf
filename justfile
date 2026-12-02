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
    zig build check --watch -fincremental

debug:
    @just build
    gdb ./zig-out/bin/wtf -ex 'break main.main' -ex 'run'

debug-kitty:
    @just build
    kitty @ launch --type=overlay gdb ./zig-out/bin/wtf -ex 'break main.main' -ex 'run'

license:
    zig build license

clean:
    rm -rf ./zig-out
    rm -rf ./zig-pkg
    rm -rf ./.zig-cache
