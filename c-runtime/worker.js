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
    let stage = "Compiler setup";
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
        const cpp = data.language === "cpp";
        const sourceName = cpp ? "main.cpp" : "main.c";
        api.memfs.addFile(sourceName, new TextEncoder().encode(data.source));
        stage = "Compilation";
        await api.run(await api.getModule("clang"), "clang", "-cc1",
            "-triple", "wasm32-unknown-wasi", ...api.clangCommonArgs,
            cpp ? "-std=c++17" : "-std=c17", "-x", cpp ? "c++" : "c", "-emit-obj", "-O0", "-o", "main.o", sourceName);
        stage = "Linking";
        await api.run(await api.getModule("lld"), "wasm-ld", "--no-threads",
            "-z", "stack-size=1048576", "--max-memory=67108864", "-Llib/wasm32-wasi",
            "lib/wasm32-wasi/crt1.o", "main.o", ...(cpp ? ["-lc++", "-lc++abi"] : []), "-lc", "-o", "main.wasm");
        stage = "Program";
        api.memfs.setStdinStr(data.stdin);
        await api.run(await WebAssembly.compile(api.memfs.getFileContents("main.wasm")), "main");
        flush();
        self.postMessage({ type: "done" });
    } catch (error) {
        flush();
        self.postMessage({ type: "failed", text: stage + ": " + error.message });
    }
};
