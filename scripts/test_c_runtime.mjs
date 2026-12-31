import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { runInThisContext } from "node:vm";

const bundle = process.argv[2];
const runtime = bundle ?? "c-runtime";
const assets = bundle
    ? Object.fromEntries(Object.entries(runInThisContext(
        readFileSync(bundle + "/toolchain.js", "utf8") + "\ntoolchain"
      )).map(([name, encoded]) => [name, Uint8Array.from(Buffer.from(encoded, "base64")).buffer]))
    : Object.fromEntries(["clang", "lld", "memfs", "sysroot.tar", "iostream.pch"].map(name => [
        name, new Uint8Array(readFileSync(".c-toolchain/" + name)).buffer
      ]));
if (!bundle) assets["ciphone_graphics.h"] = new Uint8Array(readFileSync(runtime + "/ciphone_graphics.h")).buffer;
assert.deepEqual(new Uint8Array(assets["ciphone_graphics.h"]),
    new Uint8Array(readFileSync(runtime + "/ciphone_graphics.h")));

let events;
globalThis.self = { postMessage: event => events.push(event) };
const worker = runInThisContext(
    readFileSync(runtime + "/worker-source.js", "utf8") + "\nworkerSource"
);
runInThisContext(worker);

async function execute(source, stdin = "", language = "c") {
    events = [];
    await self.onmessage({ data: { assets, source, stdin, language } });
    return {
        last: events.at(-1),
        stages: events.filter(event => event.type === "stage").map(event => event.text),
        output: events.filter(event => event.type === "output").map(event => event.text).join("")
    };
}

const result = await execute(`
#include <stdio.h>
#include <stdlib.h>

struct Pair { int left, right; };

static int total(const struct Pair *pairs, int count) {
    int result = 0;
    for (int i = 0; i < count; i++) {
        result += pairs[i].left + pairs[i].right;
    }
    return result;
}

int main(void) {
    struct Pair *pairs = malloc(2 * sizeof *pairs);
    if (!pairs) return 1;
    if (scanf("%d", &pairs[0].left) != 1) return 2;
    pairs[0].right = 2;
    pairs[1] = (struct Pair){3, 4};
    printf("total=%d\\n", total(pairs, 2));
    free(pairs);
    return 0;
}
`, "9\n");
assert.equal(result.last.type, "done", JSON.stringify(result));
assert.equal(result.output, "total=18\n");

const invalid = await execute("int main(void) { return missing; }");
assert.equal(invalid.last.type, "failed");
assert.match(invalid.output, /main\.c:1:/);
assert.match(invalid.output, /undeclared identifier/);

const cpp = await execute("class Example {}; int main(void) { return 0; }");
assert.equal(cpp.last.type, "failed");

const nonzero = await execute("int main(void) { return 7; }");
assert.equal(nonzero.last.type, "failed");
assert.match(nonzero.last.text, /7/);
console.log("C17 compilation, stdin, stdout, diagnostics and exit status passed.");

const cppResult = await execute(`
#include <iostream>
#include <vector>
int main() {
    const std::vector<int> numbers{1, 2, 3};
    std::cout << "Hello from C++!";
    for (int number : numbers) std::cout << ' ' << number;
    std::cout << '\\n';
}
`, "", "cpp");
assert.equal(cppResult.last.type, "done", JSON.stringify(cppResult));
assert.equal(cppResult.output, "Hello from C++! 1 2 3\n");
assert.ok(cppResult.stages.includes("Compiling with precompiled iostream"));

const cppInput = await execute("#include <iostream>\nint main() { int value; std::cin >> value; std::cout << value * 2; }", "21\n", "cpp");
assert.equal(cppInput.last.type, "done");
assert.equal(cppInput.output, "42");

const invalidCpp = await execute("int main() { return missing; }", "", "cpp");
assert.equal(invalidCpp.last.type, "failed");
assert.match(invalidCpp.output, /main\.cpp:1:/);
console.log("C++17 compilation, standard library, input and diagnostics passed.");

const starterSwift = readFileSync("sources/Examples.swift", "utf8");
const starter = starterSwift.split('static let welcomeCpp = """')[1].split('"""')[0].replaceAll("\\\\n", "\\n");
const starterResult = await execute(starter, "", "cpp");
assert.equal(starterResult.last.type, "done", JSON.stringify(starterResult));
assert.equal(starterResult.output, "Hello from C++! 1 2 3\n");
assert.deepEqual(starterResult.stages, [
    "Loading compiler", "Compiling source", "Loading linker",
    "Linking program", "Loading program", "Running program"
]);
console.log("C++ starter and stage messages passed.");

const cppWithMacro = await execute("#define LOCAL_OPTION 1\n#include <iostream>\nint main() { std::cout << LOCAL_OPTION; }", "", "cpp");
assert.equal(cppWithMacro.last.type, "done");
assert.equal(cppWithMacro.output, "1");
assert.ok(cppWithMacro.stages.includes("Compiling source"));

const demo = readFileSync(runtime + "/graphics-demo.c", "utf8");
await execute(demo);
assert.equal(events.at(-1).type, "frame", JSON.stringify(events));
assert.deepEqual(events.find(event => event.type === "graphics").commands, [["width", 320], ["height", 320]]);
events = [];
await self.onmessage({ data: { type: "touch", x: 100, y: 140, down: true } });
await self.onmessage({ data: { type: "tick", time: 3000 } });
assert.ok(events.some(event => event.type === "graphics" &&
    event.commands.some(command => command[0] === "arc" && command[1] === 100 && command[2] === 140)));
assert.equal(events.at(-1).type, "frame");
console.log("C graphics window, animation and touch callback passed.");
const staticCpp = await execute(`
#include <ciphone_graphics.h>
int main() {
    graphics_open(240, 160);
    graphics_color("#53dcca");
    graphics_rect(10, 15, 100, 60);
}
`, "", "cpp");
assert.equal(staticCpp.last.type, "done", JSON.stringify(staticCpp));
assert.ok(events.some(event => event.type === "graphics" &&
    event.commands.some(command => command[0] === "fillRect")));
console.log("C++ graphics drawing passed.");

const clockResult = await execute(`
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <time.h>

int main(void) {
    struct timespec now, start, end;
    time_t current = time(NULL);
    if (current <= 0 || clock_gettime(CLOCK_REALTIME, &now)) return 1;
    if (now.tv_sec < current || now.tv_sec > current + 5) return 2;
    if (now.tv_nsec < 0 || now.tv_nsec >= 1000000000L) return 3;
    if (clock_gettime(CLOCK_MONOTONIC, &start) ||
        clock_gettime(CLOCK_MONOTONIC, &end)) return 4;
    if (end.tv_sec < start.tv_sec ||
        (end.tv_sec == start.tv_sec && end.tv_nsec < start.tv_nsec)) return 5;
    puts("clock OK");
    return 0;
}
`);
assert.equal(clockResult.last.type, "done", JSON.stringify(clockResult));
assert.equal(clockResult.output, "clock OK\n");
console.log("WASI realtime and monotonic clocks passed.");
