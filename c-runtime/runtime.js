"use strict";

let worker;
function send(message) {
    window.webkit.messageHandlers.cRuntime.postMessage(message);
}
function stopC() {
    if (worker) worker.terminate();
    worker = null;
    activePointer = null;
}
function runC(source, stdin, run, language) {
    stopC();
    resetGraphics();
    const url = URL.createObjectURL(new Blob([workerSource], { type: "text/javascript" }));
    try {
        const current = new Worker(url);
        worker = current;
        current.onmessage = ({ data }) => {
            if (worker !== current) return;
            if (data.type === "graphics") {
                paintGraphics(data.commands);
                if (!graphicsOpen) {
                    graphicsOpen = true;
                    send({ type: "graphics", run });
                }
                return;
            }
            if (data.type === "frame") {
                requestAnimationFrame(time => {
                    if (worker === current) current.postMessage({ type: "tick", time });
                });
                return;
            }
            send({ ...data, run });
            if (data.type === "done" || data.type === "failed") stopC();
        };
        current.onerror = (error) => {
            if (worker !== current) return;
            send({ type: "failed", text: error.message || "C worker failed.", run });
            stopC();
        };
        const assets = {};
        for (const [name, encoded] of Object.entries(toolchain)) {
            if (name === "iostream.pch" && language !== "cpp") continue;
            if (typeof Uint8Array.fromBase64 === "function") {
                assets[name] = Uint8Array.fromBase64(encoded).buffer;
            } else {
                const decoded = atob(encoded);
                const bytes = new Uint8Array(decoded.length);
                for (let i = 0; i < decoded.length; i++) bytes[i] = decoded.charCodeAt(i);
                assets[name] = bytes.buffer;
            }
        }
        current.postMessage({ source, stdin, assets, language }, Object.values(assets));
    } finally {
        URL.revokeObjectURL(url);
    }
}
if (typeof toolchain === "object" && typeof workerSource === "string") send({ type: "ready" });
