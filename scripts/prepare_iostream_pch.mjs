import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { runInThisContext } from "node:vm";

const cache = process.argv[2] ?? ".c-toolchain";
const read = (name) => new Uint8Array(readFileSync(join(cache, name))).buffer;
runInThisContext(readFileSync(join(cache, "shared.js"), "utf8"));
const api = new API({
    readBuffer: async (name) => read(name),
    compileStreaming: (name) => WebAssembly.compile(read(name)),
    hostWrite: (text) => process.stderr.write(text)
});
api.hostLog = () => {};
api.hostLogAsync = (_, promise) => promise;
await api.ready;
api.memfs.addFile("iostream-pch.hpp", "#include <iostream>\n");
await api.run(await api.getModule("clang"), "clang", "-cc1",
    "-triple", "wasm32-unknown-wasi", ...api.clangCommonArgs,
    "-std=c++17", "-x", "c++-header", "-emit-pch", "-O0",
    "-o", "iostream.pch", "iostream-pch.hpp");
const pch = api.memfs.getFileContents("iostream.pch");
if (pch.length === 0) throw new Error("Clang did not produce an iostream precompiled header.");
writeFileSync(join(cache, "iostream.pch"), pch);
