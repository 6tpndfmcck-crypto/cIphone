# cIphone

<img src="sources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="96" alt="cIphone app icon">

A local C workspace for iPhone, based on PyPhone’s editor, console, and file browser.

## Download

Get the unsigned IPA from [cIphone v0.3-beta.0](https://github.com/6tpndfmcck-crypto/cIphone/releases/tag/v0.3-beta.0).

This beta reports version `0.3.0` on the phone and uses the bundle ID `co.angelintheskies.ciphone`. If you installed an earlier beta with `com.example.ciphone`, copy your `.c` files from its Files folder before removing it, then import them into the new app.

## Run a C program

Open the app, edit `hello.c`, and tap **Run**. Clang compiles the file as C17 to WebAssembly and WebKit executes it locally. The compiler and standard library ship with the app, so it can compile offline. Compiler errors and program output appear in Console. Tap **Stop** to end a running program.

```c
#include <stdio.h>

int main(void) {
    puts("Hello, cIphone!");
    return 0;
}
```

For programs using `scanf` or `fgets`, enter the input under **Settings → C runtime → Standard input** before running. Input is supplied as a fixed buffer, then reads return EOF.

This first version compiles one C file at a time. It supports the bundled C standard library and runs with an in-memory filesystem. It does not provide C++, external libraries, system processes, native iOS API calls, shared headers from Files, or live interactive input.

## Terminal

The Terminal tab has a compact command bar with history and a menu for copying or clearing the output. Type `help` for the available built-in commands. Use **Run** in the editor to compile C. The C/C++ header mark reflects the project direction. This beta runs C17.

## Build

On macOS with Xcode and XcodeGen, run `bash scripts/prepare_c_runtime.sh`, then `xcodegen generate`. Open `cIphone.xcodeproj` to run on the simulator or sign for a device. GitHub Actions builds an unsigned iPhone IPA and uploads it as an artifact.

The build bundles the pinned [wasm-clang](https://github.com/binji/wasm-clang) toolchain and its upstream license notices. cIphone’s original code and the inherited PyPhone code are distributed under the [MIT License](LICENSE).
