# Building 1st Edition UNIX on macOS

`build-mac.sh` is a macOS-friendly wrapper around the repository's Makefiles. It
checks for the required tools, initializes the SIMH submodule, and provides
simple commands for building, cleaning, rebuilding, and running the system.

The instructions here were tested on macOS with the Xcode Command Line Tools
and build natively on both Apple Silicon and Intel Macs. Rosetta is not
required.

## Requirements

- macOS
- **Xcode Command Line Tools** (provides `make`, `cc`, `git`, `python3`, and
  `patch`):

  ```sh
  xcode-select --install
  ```

- Network access on the first build, to fetch the SIMH submodule
- A terminal

You can check the tools with:

```sh
xcode-select -p
python3 --version
make --version
```

If `python3` is missing even after installing the Command Line Tools, install
Python with Homebrew:

```sh
brew install python
```

## Quick start

From the repository root:

```sh
chmod +x build-mac.sh    # only needed once
./build-mac.sh           # show help
./build-mac.sh build     # build everything
./build-mac.sh run       # boot UNIX
```

At the UNIX `login:` prompt, log in as `root`. To leave the simulator, press
**Ctrl-E**, then type `q` and press Return.

## Commands

Run `./build-mac.sh` with no arguments, or `./build-mac.sh help`, to display the same
help text.

| Command | Description |
| --- | --- |
| `./build-mac.sh build` | Check prerequisites, initialize `tools/simh`, compile the host tools, build the kernel, and create the disk images. |
| `./build-mac.sh clean` | Remove build intermediates and the `images/` directory. Compiled tools are kept, so the next build starts faster. |
| `./build-mac.sh rebuild` | Run `clean` and then `build`. This is the normal way to rebuild after changing kernel sources. |
| `./build-mac.sh distclean` | Remove everything `clean` removes, plus compiled host tools and SIMH build output. The SIMH source checkout is kept. |
| `./build-mac.sh run` | Build anything missing or out of date, then start UNIX in the SIMH PDP-11 simulator. |
| `./build-mac.sh help` | Show command help. |

### What each command actually runs

| Script command | Underlying command(s) |
| --- | --- |
| `build` | `make -C tools` then `make -C build install` |
| `clean` | `make -C build clean` |
| `rebuild` | `make -C build clean`, then a full build |
| `distclean` | `make -C build distclean` then `make -C tools clean` |
| `run` | `make run` |

The wrapper does not change the upstream Makefiles. Plain `make` still works as
described in the main [README](README.md).

## Build output

After a successful build, the bootable images are in `images/`:

```text
images/
├── m792low.load
├── rf0.dsk
└── rk0.dsk
```

The compiled host tools are in `tools/`:

- `tools/pdp11` — SIMH PDP-11 simulator
- `tools/mkfs` — filesystem builder
- `tools/ml` — PDP-11 assembler
- `tools/apout/apout` — PDP-11 userland emulator

Intermediate kernel sources and filesystem trees stay in `build/`.

These files are generated and ignored by Git. Do not edit them directly;
change the tracked sources and rebuild instead.

## Running UNIX

Start the system with:

```sh
./build-mac.sh run
```

You should see the simulator banner and a `login:` prompt. Log in as `root`.
Useful commands include `ls -l` and `chdir`. The only editor installed is `ed`.

To allow additional remote logins, telnet to `localhost` port `5555` while the
simulator is running. To shut down, press **Ctrl-E** in the simulator window,
then type `q`.

## Clean versus distclean

- Use **`clean`** when you want to rebuild the kernel and disk images but keep
  the host tools. This is the quick option.
- Use **`rebuild`** for the normal "start from scratch and build again"
  workflow.
- Use **`distclean`** when the toolchain, compiler, or SIMH checkout seems
  stale, or before handing the repository to someone else. The next build will
  recompile the tools but will not re-download the SIMH submodule.

## Troubleshooting

### `xcrun: error: invalid active developer path` or missing `make`/`cc`

The Command Line Tools are missing or broken. Reinstall them:

```sh
xcode-select --install
```

If the tools were previously installed but are broken, reset the path:

```sh
sudo xcode-select --reset
```

### `python3: command not found`

Install Python through Homebrew:

```sh
brew install python
```

The build uses Python for `tools/fixaout.py` and `tools/mktape.py`.

### SIMH submodule is empty or fails to download

`build` initializes `tools/simh` automatically. If the download fails, check
your network and run:

```sh
git submodule update --init --recursive
```

### `Permission denied: ./build-mac.sh`

Mark the script executable:

```sh
chmod +x build-mac.sh
```

### The build fails partway through

First retry:

```sh
./build-mac.sh rebuild
```

If it still fails, remove all generated state and build from scratch:

```sh
./build-mac.sh distclean
./build-mac.sh build
```

### A previous non-macOS build left stale objects

Run `./build-mac.sh distclean` and then `./build-mac.sh build`. This removes host tool
binaries and SIMH build output while keeping the checked-out SIMH sources.

### `make` is an old version

macOS ships GNU Make 3.81, which works with this repository. A newer GNU Make
from Homebrew also works.
