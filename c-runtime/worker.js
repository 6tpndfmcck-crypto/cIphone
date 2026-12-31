"use strict";

let output = "";
let emitted = 0;
const outputLimit = 256 * 1024;

function flush() {
    if (output) self.postMessage({ type: "output", text: output });
    output = "";
}

function write(text) {
    if (emitted >= outputLimit) return;
    output += text.slice(0, outputLimit - emitted);
    emitted += text.length;
    if (emitted >= outputLimit) output += "\n[Output limit reached]\n";
    if (output.includes("\n") || output.length >= 4096) flush();
}

self.onmessage = async ({ data }) => {
    if (data.type === "tick" || data.type === "touch") {
        handleGraphicsEvent(data);
        return;
    }
    let stage = "Preparing toolchain";
    function updateStage(text) {
        stage = text;
        self.postMessage({ type: "stage", text });
    }
    try {
        const api = new API({
            readBuffer: async (name) => data.assets[name],
            compileStreaming: (name) => WebAssembly.compile(data.assets[name]),
            hostWrite: write
        });
        // Suppress the upstream demo’s status lines. Keep program and compiler output.
        api.hostWrite = () => {};
        api.hostLog = () => {};
        api.hostLogAsync = (_, promise) => promise;
        await api.ready;
        if (data.assets["ciphone_graphics.h"]) {
            api.memfs.addFile("include/ciphone_graphics.h", data.assets["ciphone_graphics.h"]);
        }
        const cpp = data.language === "cpp";
        const sourceName = cpp ? "main.cpp" : "main.c";
        api.memfs.addFile(sourceName, new TextEncoder().encode(data.source));
        // Only attach the PCH when iostream is the first directive. Macros or
        // other headers before it may affect how the standard headers compile.
        const precompiled = cpp && data.assets["iostream.pch"] &&
            /^\s*#\s*include[^\S\r\n]+<iostream>[^\S\r\n]*(?:\r?\n|$)/.test(data.source);
        if (precompiled) {
            api.memfs.addFile("iostream-pch.hpp", "#include <iostream>\n");
            api.memfs.addFile("iostream.pch", data.assets["iostream.pch"]);
        }
        updateStage("Loading compiler");
        const clang = await api.getModule("clang");
        updateStage(precompiled ? "Compiling with precompiled iostream" : "Compiling source");
        await api.run(clang, "clang", "-cc1",
            "-triple", "wasm32-unknown-wasi", ...api.clangCommonArgs,
            cpp ? "-std=c++17" : "-std=c17", "-x", cpp ? "c++" : "c", "-emit-obj", "-O0",
            ...(precompiled ? ["-include-pch", "iostream.pch"] : []), "-o", "main.o", sourceName);
        updateStage("Loading linker");
        const lld = await api.getModule("lld");
        updateStage("Linking program");
        await api.run(lld, "wasm-ld", "--no-threads", "--export-dynamic",
            "-z", "stack-size=1048576", "--max-memory=67108864", "-Llib/wasm32-wasi",
            "lib/wasm32-wasi/crt1.o", "main.o", ...(cpp ? ["-lc++", "-lc++abi"] : []), "-lc", "-lcanvas", "-o", "main.wasm");
        updateStage("Loading program");
        const program = await WebAssembly.compile(api.memfs.getFileContents("main.wasm"));
        api.memfs.setStdinStr(data.stdin);
        updateStage("Running program");
        const app = await api.run(program, "main");
        flushGraphics();
        flush();
        if (app && animationRequested) {
            touchTarget = app.exports.ciphone_touch;
            self.postMessage({ type: "stage", text: "Drawing frames" });
            self.postMessage({ type: "frame" });
        } else {
            self.postMessage({ type: "done" });
        }
    } catch (error) {
        flush();
        self.postMessage({ type: "failed", text: stage + ": " + error.message });
    }
};
