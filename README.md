# Parin

[![License](https://img.shields.io/github/license/Kapendev/parin)](LICENSE)
[![DUB](https://img.shields.io/dub/v/parin)](https://code.dlang.org/packages/parin)
[![Website](https://img.shields.io/badge/website-kapendev.xyz%2Fparin-blue)](https://kapendev.xyz/parin/)
[![Docs](https://img.shields.io/badge/docs-dlang.uk%2Fparin-blue)](https://dlang.uk/parin/index.html)

A delightfully simple 2D game engine for the [D programming language](https://dlang.org/).
It's easy to set up, hackable, and comes with the essentials built in.

![Parin demo](https://github.com/user-attachments/assets/650c9a3f-7392-48dd-836a-477d8dbd4c94)

## Why Parin

It has a cute API.
If you like [Processing](https://processing.org/) or [RPGMaker](https://www.rpgmakerweb.com/) vibes, then Parin is for you.
Its main ideas are:

- **Code-driven design**: No engine-mandated architecture, so gameplay code can be structured however fits the game.
- **Flexible abstraction**: Garbage collection is available for convenience, with the option to drop to manual management or avoid it entirely.
- **Modular foundation**: Most of Parin is built on [Joka](https://github.com/Kapendev/joka), a portable utility library that can be used on its own (see this [raylib example](https://kapendev.itch.io/k-merge-with-me)).
- **Batteries included**: Sensible defaults for common needs ([animation helpers](examples/basics/_012_sprite.d), [path finding](examples/basics/_028_path_finding.d), [screen shake](examples/basics/_029_camera_shake.d), etc.).
- **Fast compiles**: About 0.6 s with DMD on a Ryzen 3 2200G.

Basic code example:

```d
import parin;

// Called every frame while the game is running.
bool hello(float dt) {
    lockResolution(320, 180);
    drawText("Helloo!!!", mouse);
    return false;
}

// Creates a main function that calls the given function.
mixin runDemo!hello;
```

Major features:

- [Pixel-perfect physics engine](examples/basics/_008_platformer.d)
- [Flexible dialogue system](examples/basics/_017_story.d)
- [Atlas-based animation library](examples/basics/_012_sprite.d)
- [Efficient tile map structures](examples/basics/_011_map.d)
- [Simple UI library (WIP)](examples/basics/_023_ui.d)
- [Steamworks](source/parin/bindings/steam.d), [ENet](source/parin/bindings/enet.d), [microui](source/parin/addons/microui.d), ...

## Quick Start

This section shows how to install Parin using [DUB](https://dub.pm/).
Create a new folder and run the following commands inside it to open a window:

```sh
dub init -t parin
dub run
```

Available starting templates:

```sh
dub init -t parin -- basic  # Minimal ready/update/finish game
dub init -t parin -- entity # Union-based entity template
```

### Install Without DUB

The [scripts](scripts/) folder contains several scripts for using Parin without DUB.
Create a new folder and run the following to set up a new project.

Prepare the folder:

```sh
git clone --depth 1 https://github.com/Kapendev/parin parin_package
./parin_package/scripts/prepare
# Or: .\parin_package\scripts\prepare.bat
```

Run the project:

```sh
./parin_package/scripts/run
# Or: .\parin_package\scripts\run.bat
```

### Required Libraries on Linux

Some libraries for sound, graphics, and input handling are required before using Parin on Linux.
Below are installation commands for some Linux distributions.

Ubuntu:

```sh
sudo apt install libasound2-dev libx11-dev libxrandr-dev libxi-dev libgl1-mesa-dev libglu1-mesa-dev libxcursor-dev libxinerama-dev libwayland-dev libxkbcommon-dev
```

Fedora:

```sh
sudo dnf install alsa-lib-devel mesa-libGL-devel libX11-devel libXrandr-devel libXi-devel libXcursor-devel libXinerama-devel libatomic
```

Arch:

```sh
sudo pacman -S alsa-lib mesa libx11 libxrandr libxi libxcursor libxinerama
```

Void:

```sh
sudo xbps-install make alsa-lib-devel libglvnd-devel libX11-devel libXrandr-devel libXi-devel libXcursor-devel libXinerama-devel mesa MesaLib-devel
```

## Documentation

Start with the [examples](examples/) folder or the [cheatsheet](CHEATSHEET.md) for a quick overview.
For more details, see the [tour page](TOUR.md) or [dlang.uk/parin](https://dlang.uk/parin/index.html).
The [DDOX](https://github.com/dlang/ddox) documentation engine can also be used to create an overview with:

```sh
git clone --depth=1 https://github.com/Kapendev/parin parin_package
cd parin_package
dub run -b ddox
```

Articles:

- Latest: [I Stopped Fighting My Tools](https://blog.dlang.org/2026/05/29/i-stopped-fighting-my-tools-and-built-a-game-engine-in-d/)
- More: [dev.to/kapendev](https://dev.to/kapendev)
- Archive: [assets/archive](assets/archive)

Videos:

- [Make Your First Pixel Art Game](https://youtu.be/CGABNKX8BJA)

## Web Builds

Parin includes a build script for the web in the [packages](packages/) folder.
Building **requires** [LDC](https://github.com/ldc-developers/ldc/releases).
Without the `-betterc` flag, it also requires the `ldc*-addon-wasi` add-on, unpacked into the LDC folder.
The add-on is available on the LDC GitHub releases.

Run the script inside the project folder:

```sh
dub run parin:web -- -betterc
dub run parin:server
```

While working on a game, leave the server running.
After each change, build again and reload the page.

The `parin:web` script writes these files to the `web` folder:

- `index.html`: The page.
- `index.wasm`: The game.
- `index.data`: The files of the `assets` folder.

API:

```
Usage:
  dub run parin:web -- [flags] [libs]
Flags:
  -help     Show this.
  -betterc  Use the `-betterC` flag.
  -libc     Use wasi-libc instead of the wasip1libc module.
  -release  Use the `-release` flag.
Libs:
  Any non-flag argument is linked as an extra library.
  Example: dub run parin:web -- web/libbox2d.a
```

### Uploading to itch.io

1. Open the web folder.
2. Select the `index.*` files and add them to a ZIP file.
3. Go to itch.io and create a new project.
4. Under "Kind of project", choose "HTML."
5. Upload the ZIP file and enable the option "This file will be played in the browser."
6. Ignore everything in "Frame options" except "Fullscreen button."

## Ideas

If you notice anything missing, feel free to open an [issue](https://github.com/Kapendev/parin/issues)!
You can also share things in the [GitHub discussions](https://github.com/Kapendev/parin/discussions).
Most ideas are welcome, except hot reloading.

Small extras that don't belong in the core can live in the [addons](source/parin/addons) folder as single-file [D](https://youtu.be/VDvYDaTjMqc) libraries.
Open a PR and add the file there.

## Frequently Asked Questions

### Is there a list of games made with Parin?

- [OPERATION SPACE WORLD CLEANER 2020](https://kapendev.itch.io/operation-space-world-cleaner-2020)
- [Knightfall](https://gini-games.itch.io/knightfall)
- [K, Merge With Me](https://kapendev.itch.io/k-merge-with-me)
- [Twenty Seconds, Twenty Steps](https://kapendev.itch.io/twenty-seconds-twenty-steps)
- [Worms Within](https://kapendev.itch.io/worms-within)
- [Clean & Haunted](https://kapendev.itch.io/clean-haunted)
- [Runani](https://kapendev.itch.io/runani)
- [A Short Metamorphosis](https://kapendev.itch.io/a-short-metamorphosis)

### Can I use Parin for HD games?

Yes. Use `Filter.linear` for smooth textures, or `Filter.trilinear` if they are often drawn much smaller than their real size.
See the [mipmaps](examples/basics/_030_mipmaps.d) example.

### Does Parin have a scene or entity system?

No. However, there are examples of how to build them using the `Union` type in the examples folder:

- [Entity system](examples/basics/_018_entity.d)
- [State (Scene) system](examples/basics/_019_state.d)

### Does Parin have a scripting language?

No general-purpose scripting language. Parin includes [rin](packages/rin) for dialogue scripts.
The following projects might also be useful:

- [wren-port](https://github.com/AuburnSounds/wren-port): A port of the Wren programming language to D.
- [arsd.script](https://arsd-official.dpldocs.info/arsd.script.html): The language is based on a hybrid of D and Javascript.
- [bindbc-lua](https://github.com/BindBC/bindbc-lua): Static & dynamic D bindings to the C API of Lua.

### Any other libraries that I can use?

- [arsd.ini](https://github.com/adamdruppe/arsd/blob/master/ini.d): INI configuration file support.
- [newsdlang](https://codeberg.org/ZILtoid1991/newsdlang): SDLang/XDL configuration file support.
- [dex-cf](https://codeberg.org/configuration-file/d): CF (Configuration File) support.
- [dtiled](https://github.com/rcorre/dtiled): D language parser for Tiled map files.
- [text-mode](https://github.com/AuburnSounds/text-mode): Virtual text mode with 8x8 Unicode font and markup language.
- [Gamut](https://github.com/AuburnSounds/gamut): Image encoding and decoding library.
- [gameserver](https://github.com/schveiguy/gameserver): Simple game server for toying with online games.

### Can I release on Steam or make multiplayer games?

Yes. Parin includes bindings for [Steamworks](https://partner.steamgames.com/doc/sdk) and [ENet](https://github.com/lsalzman/enet) in `parin.bindings`.
See the [integration](examples/integrations/) examples.
The binaries themselves are not included, so they need to be downloaded or built and linked separately.

### Recommended tools?

- Editor: [Zed](https://zed.dev/)
- Levels: [Tiled](https://www.mapeditor.org/)
- Art: [Pixelorama](https://orama-interactive.itch.io/pixelorama), [GIMP](https://www.gimp.org/)
- Sounds: [Bfxr](https://www.bfxr.net/), [Jfxr](https://jfxr.frozenfractal.com/)

For Zed, install the [Path Server](https://github.com/kunlinglio/path-server) extension to get autocomplete for paths inside the assets folder.

### How can I load an asset outside of the assets folder?

Call `setIsUsingAssetsPath(false)` to disable the default behavior.
Or `setAssetsPath(assetsPath.pathDirName)` to load from the executable's folder.

### How can I hot reload assets or code?

Hot reloading is not supported out of the box because I (Kapendev) don't care about that feature.
The [arsd](https://github.com/adamdruppe/arsd) libraries may help.

### How can I test dialogue scripts?

With Rin, a small tool that runs dialogue scripts in the terminal.
See [packages/rin](packages/rin) for how to use it.

### How can I reduce the compiled binary size?

One option is disabling audio with the `ParinNoAudio` version.
Audio-related functions become no-ops, allowing the linker to drop them (about 426 KB).

Example:

```sh
ldc2 ... -d-version=ParinNoAudio
```

The final executable can also be compressed with a tool like [UPX](https://upx.github.io/):

```sh
upx -9 app
```

The smallest expected size is around a few hundred kilobytes (about 385 KB last time checked).

### Are the Parin assets free to use?

Yes. Be sure to check the associated [README](assets/README.md) for any licensing notes.

### Is Parin a raylib wrapper?

No. Raylib is one of its backends.
There is also a custom web backend (WebGL2, WASI p1, no external dependencies).
Contributions are welcome.

### Why WebGL2 and not WebGPU?

Because WebGL2 works almost everywhere while WebGPU doesn't.

### Why WASI p1 and not the latest WASI?

Because WASI p1 is the only API that works out of the box.
The latest versions requeire a different code setup, working with WIT files, and a special CLI tool (see [WebAssembly Component Model](https://component-model.bytecodealliance.org/)).
All this complexity might make sense for some projects, but not for this one.

The WASI version also doesn't matter because WebAssembly by itself if a DIY platform.
A web browser, for example, does not provide a WASI. Parin has it's own custom WASI layer on top of the browser.
