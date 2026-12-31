# cIphone

<img src="sources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="96" alt="cIphone app icon">

A local C and C++ workspace for iPhone, based on PyPhone’s editor, console, and file browser.

## Download

Get the unsigned IPA from [cIphone v1.0-alpha.0](https://github.com/6tpndfmcck-crypto/cIphone/releases/tag/v1.0-alpha.0).

This release reports version `1.0.0` on the phone and uses the bundle ID `co.angelintheskies.ciphone`. If you installed an earlier beta with `com.example.ciphone`, copy your `.c` files from its Files folder before removing it, then import them into the new app.

Version `1.0.0` adds C++17. Find `hello.c` and `hello.cpp` in the Files tab and run them individually. Existing files with those names are preserved.

## Run a C or C++ program

Open `hello.c` or `hello.cpp` and tap **Run**. Clang compiles `.c` files as C17 and `.cpp` files as C++17. WebKit executes the compiled WebAssembly locally. The compiler and standard library ship with the app, so it can compile offline. Compiler errors and program output appear in Console. The status shows which stage is active. Tap **Stop** to end a run and see its last stage.

```c
#include <stdio.h>

int main(void) {
    puts("Hello, cIphone!");
    return 0;
}
```

For programs using `scanf` or `fgets`, enter the input under **Settings → C runtime → Standard input** before running. Input is supplied as a fixed buffer, then reads return EOF.

cIphone precompiles `<iostream>` when it is the first include to reduce compile work on iPhone. This path passed a `std::cout` test on an iPhone. For an alternate I/O path, use `printf` and `scanf`.

The current build compiles one source file at a time and includes the C and C++ standard libraries. Programs use an in-memory filesystem. C++ exceptions, multiple source files, external libraries, native iOS API calls, and live interactive input are outside this alpha’s scope.

## Graphics window

The graphics test build shows version `1.0.1` in Settings. The published `1.0.0` release does not include the graphics header or demo.

In **Files → Examples**, open **Touch graphics demo** and tap **Run**. Drag on the canvas to move the ball and tap **Close** to stop it. The graphics build works offline and the console still captures program output.

Include `<ciphone_graphics.h>` from either C or C++. Use `graphics_open(width, height)` to open the window, and `graphics_rect`, `graphics_circle`, and `graphics_text` to draw. The [demo source](c-runtime/graphics-demo.c) shows how to request animation frames and receive touch coordinates. For C++ callbacks, use `extern "C"`. This API provides one 2D canvas per run.

C and C++ programs can read the wall clock and monotonic time, including through `time()` and `clock_gettime()`. CPU-time clocks and sleep are outside the current runtime support.

## Terminal

The Terminal tab has a compact command bar with history and a menu for copying or clearing the output. Type `help` for the available built-in commands. Use **Run** in the editor to compile C or C++.

## Build

On macOS with Xcode, XcodeGen, and Node.js, run `bash scripts/prepare_c_runtime.sh`, then `xcodegen generate`. Open `cIphone.xcodeproj` to run on the simulator or sign for a device. GitHub Actions builds an unsigned iPhone IPA and uploads it as an artifact.

The build bundles the pinned [wasm-clang](https://github.com/binji/wasm-clang) toolchain and its upstream license notices. cIphone’s original code and the inherited PyPhone code are distributed under the [MIT License](LICENSE).
