#!/usr/bin/env python3
"""Serve the small debugfs read-only command subset over an extracted root tree."""
from __future__ import annotations

import os
import shlex
import shutil
import stat
import sys
from pathlib import Path


def fail(message: str) -> int:
    print(f"debugfs-rootfs: {message}", file=sys.stderr)
    return 1


def resolve(root: Path, raw: str) -> Path:
    if not raw.startswith("/"):
        raise ValueError(f"expected absolute image path, got {raw!r}")
    candidate = root / raw.lstrip("/")
    if not os.path.lexists(candidate):
        raise FileNotFoundError(raw)
    resolved = candidate.resolve(strict=True)
    resolved.relative_to(root)
    return resolved


def copy_tree(source: Path, destination: Path, root: Path) -> None:
    destination.mkdir(parents=True, exist_ok=True)
    for entry in source.iterdir():
        target = destination / entry.name
        if entry.is_symlink():
            try:
                resolved = entry.resolve(strict=True)
                resolved.relative_to(root)
            except (OSError, ValueError):
                continue
            if resolved.is_dir():
                copy_tree(resolved, target, root)
            elif resolved.is_file():
                shutil.copyfile(resolved, target)
        elif entry.is_dir():
            copy_tree(entry, target, root)
        elif entry.is_file():
            shutil.copyfile(entry, target)


def main() -> int:
    if len(sys.argv) != 3:
        return fail("usage: debugfs-rootfs.py <debugfs command> <root>")
    command, root_arg = sys.argv[1:]
    root = Path(root_arg).resolve(strict=True)
    try:
        args = shlex.split(command)
        if not args:
            return fail("empty command")
        if args[0] == "stat" and len(args) == 2:
            path = resolve(root, args[1])
            kind = "directory" if path.is_dir() else "regular file"
            print(f"Inode: 1 Type: {kind}")
        elif args[0] == "cat" and len(args) == 2:
            sys.stdout.buffer.write(resolve(root, args[1]).read_bytes())
        elif args[0] == "dump" and len(args) == 3:
            shutil.copyfile(resolve(root, args[1]), args[2])
        elif args[0] == "rdump" and len(args) == 3:
            copy_tree(resolve(root, args[1]), Path(args[2]), root)
        elif args[0] == "ls" and len(args) == 3 and args[1] == "-p":
            directory = resolve(root, args[2])
            if not directory.is_dir():
                return fail(f"not a directory: {args[2]}")
            for entry in sorted(directory.iterdir(), key=lambda item: item.name):
                info = entry.lstat()
                if stat.S_ISDIR(info.st_mode):
                    mode = 0o040755
                    size = 0
                elif stat.S_ISLNK(info.st_mode):
                    mode = 0o120777
                    size = info.st_size
                else:
                    mode = 0o100644
                    size = info.st_size
                print(f"/1/{mode:06o}/0/0/{entry.name}/{size}/")
        else:
            return fail(f"unsupported command {command!r}")
    except FileNotFoundError:
        # debugfs reports a missing path but returns success; the overlay
        # builder probes several optional modules this way under `set -e`.
        if args[0] == "dump" and len(args) == 3:
            Path(args[2]).unlink(missing_ok=True)
        return 0
    except (OSError, ValueError) as error:
        return fail(str(error))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
