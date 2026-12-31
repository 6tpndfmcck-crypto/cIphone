"use strict";

let graphicsCommands = [];
let animation = null;
let animationRequested = false;
let touchTarget = null;

function draw(operation, ...args) {
    if (graphicsCommands.length >= 4096) {
        throw new Error("Too many drawing operations in one frame.");
    }
    graphicsCommands.push([operation, ...args]);
}

function flushGraphics() {
    if (graphicsCommands.length) self.postMessage({ type: "graphics", commands: graphicsCommands });
    graphicsCommands = [];
}

const canvas = {
    set width(value) { draw("width", Math.min(1024, Math.max(1, value))); },
    set height(value) { draw("height", Math.min(1024, Math.max(1, value))); }
};

const ctx2d = {
    beginPath() { draw("beginPath"); },
    arc(x, y, radius, start, end, anticlockwise) { draw("arc", x, y, radius, start, end, Boolean(anticlockwise)); },
    fill(rule) { draw("fill", rule); },
    fillRect(x, y, width, height) { draw("fillRect", x, y, width, height); },
    fillText(text, x, y) { draw("fillText", text.slice(0, 4096), x, y); },
    set fillStyle(value) { draw("fillStyle", value.slice(0, 128)); },
    set font(value) { draw("font", value.slice(0, 128)); }
};

function requestAnimationFrame(callback) {
    if (animationRequested) return;
    animationRequested = true;
    animation = callback;
}

// The page sends a tick after presenting the previous frame. Only one frame
// can be in flight, including when the app is backgrounded.
function handleGraphicsEvent(data) {
    try {
        if (data.type === "tick" && animationRequested) {
            const callback = animation;
            animationRequested = false;
            callback(data.time);
            flushGraphics();
            flush();
            self.postMessage({ type: animationRequested ? "frame" : "done" });
        } else if (data.type === "touch" && touchTarget) {
            touchTarget(data.x, data.y, data.down ? 1 : 0);
            flushGraphics();
            flush();
        }
    } catch (error) {
        self.postMessage({ type: "failed", text: "Graphics: " + error.message });
    }
}
