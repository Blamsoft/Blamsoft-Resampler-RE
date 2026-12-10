# Resampler (Reason Rack Extension)

Source code for **Resampler**, a Rack Extension for Reason by [Blamsoft, Inc.](https://blamsoft.com), released under the MIT license.

> Resampler is a flexible sample rate and bit depth reducer, commonly referred to as a bit crusher. It offers many algorithms, and many go beyond typical bit crushers because they are more mathematically complex and typically used for preserving good sound quality, not crushing.
>
> (From the user manual.)

- Product ID: `com.blamsoft.Resampler` (from `Resampler/RackExtension/info.lua`)
- Version string in `info.lua`: `1.1.1f1`
- Platform: Reason Rack Extension (built with the Reason Studios RE SDK)

## License

The code in this repository is released under the [MIT License](LICENSE).

`Resampler/RackExtension/kiss_fft.c`, `kiss_fft.h` and `_kiss_fft_guts.h` are KISS FFT by Mark Borgerding. They are BSD-licensed and keep their original copyright and license notice in the source files.

## The Reason Studios RE SDK is not included

This repository does **not** contain the Reason Studios Rack Extension (Jukebox) SDK. To build this project you must download the SDK separately from Reason Studios and use it under the Reason Studios SDK license agreement. Source files `#include` SDK headers such as `Jukebox.h`, which come from that SDK.

## Repository layout

The layout mirrors Blamsoft's internal source tree, so the relative paths inside the build scripts keep working.

```
Resampler/RackExtension/   Rack Extension source, build scripts and Lua definitions
Resampler/Manual/          user manual (PDF)
```

## Building

This section only describes the build files that are in this repository. See the Reason Studios SDK documentation for how the SDK's build tools work.

1. Download the Reason Studios RE SDK from Reason Studios.
2. `Resampler/RackExtension/build45.py` sets `JUKEBOX_SDK_DIR = "../../SDK"`. Relative to `Resampler/RackExtension/`, that points to a folder named `SDK` at the root of this repository. Put the SDK there (the folder is ignored by git), or edit that line to point at your SDK.
3. `build45.py` imports the SDK's build tool from `<SDK dir>/Tools/Build` and runs it with the arguments you give it.
4. Windows: `vcvars64.bat` and `local45.bat` are Blamsoft's helper scripts. `local45.bat` runs `build45.py Win local45 64 Deployment`.
5. A Visual Studio solution is included: `Resampler.sln`.
6. `copy64r.bat` / `copy64d.bat` copy a finished build into Blamsoft's local Rack Extensions development folder. They contain Blamsoft's own Windows paths, so edit them for your machine.

## What is not in this repository

- The Reason Studios RE SDK, including SDK headers and libraries, the Jukebox SDK build tools and the RE2D tools.
- The GUI resource files under `RackExtension/GUI/resources/` (3D models, materials, scene graphs and textures), other than the Lua GUI scripts. Many of these are standard Reason Studios GUI assets, so they were left out. This repository therefore does not contain everything needed to produce a finished, installable device.
- Binary build output, source art (Photoshop and Illustrator files), demo songs, tutorials, and business documents.

## Support and contributions

This code is published as-is, without warranty (see [LICENSE](LICENSE)). Questions: https://blamsoft.com
