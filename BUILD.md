# Building your own

You need Linux and [podman](https://podman.io/). Root is not required.
```
git clone https://github.com/Korkman/shapeshiftshaver-appimage.git
cd shapeshiftshaver-appimage
./compile
```
This deletes the contents of the directory `output` and puts the new AppImages there. The comments in [compile](compile) list the options, for example to build another version of the source. `./compile aarch64` builds for 64-bit ARM. On a PC, that needs qemu-user with binfmt support and is slow. Depending on the binfmt settings, qemu does not recognize AppImages as ARM programs, and the build stops when it runs linuxdeploy. The workflow "Compile" builds on an ARM computer of GitHub instead, and attaches the result to the workflow run.

## How it works
- The source is the newest release (tag) of [alollini/ShapeShiftShaver](https://github.com/alollini/ShapeShiftShaver), without changes. To build the development version instead:
  ```
  SOURCE_REF=main ./compile
  ```
- [docker/Dockerfile](docker/Dockerfile) compiles SDL2, libdecor and the programs in Ubuntu 22.04. Newer systems can run the result, older ones cannot. The source needs GCC 11, so an older Ubuntu does not work.
- [compile-programs.sh](docker/build/compile-programs.sh) compiles ShapeShiftShaver and Basilisk II with the options which the author uses. For x86_64, it compiles ShapeShiftShaver a second time as `ShapeShiftShaver-nozero`, which does not need memory at address 0. The program switches to it by itself.
- [package.sh](docker/build/package.sh) adds the libraries with linuxdeploy and packs the AppImages.
- [AppRun.sh](docker/build/AppRun.sh) starts the program and handles the options for installing.

Three things differ from usual AppImages:
- **AppRun stays running.** When Mac OS restarts, ShapeShiftShaver closes all its files and starts itself again. Without AppRun, the AppImage would be unmounted at this moment.
- **GTK does not load modules of the host system,** because they need the host's own versions of the libraries. A copy of the database of file types is included, because GTK stops the program on systems without one.
- **`LD_LIBRARY_PATH` is not set,** and `xdg-open` is started with the environment of the host by [xdg-open.sh](docker/build/xdg-open.sh). Otherwise, programs of the host would load the bundled libraries.

## Tests
The build stops if a test fails. `SKIP_TESTS=y ./compile` leaves them out.
- The configuration must include GTK 3 and the JIT compiler. They would be left out silently otherwise.
- [source-test.sh](docker/build/source-test.sh) runs a part of the author's tests: the emulated processor must give the results of a real Power Mac G4.
- [app-test.sh](docker/build/app-test.sh) checks the libraries, the start script and the options of the finished AppImages.

They do not open a window or start Mac OS, so try a new build before relying on it.

## Releases
The workflow [release.yml](.github/workflows/release.yml) runs daily and builds the AppImages for both platforms if one of these is the case:
1. There is a new release of ShapeShiftShaver, or the newest one was edited. The AppImages become a release with the same tag, for example `r81`, and AppImage tools update them to the next release.
2. Otherwise, if the author's branch `main` or the build files of this repository have changed. The AppImages are built from `main` and replace those of the prerelease `continuous`.

If both are the case, the development version follows in the next run. Changes in this repository do not rebuild a release. To do that, or to include updated packages of Ubuntu only, start the workflow by hand and choose "release" or "continuous".

`sources.txt` in the release lists the exact versions of everything used in the build.

## Repeating the build of a release
Download `sources.txt` from the release, then:
```
git checkout $(sed -n 's/^BUILDER_COMMIT=//p' sources.txt)
INPUTS=sources.txt ./compile x86_64 # or aarch64
sha256sum output/*.AppImage
```
The checksums should be the ones in `SHA256SUMS`.
