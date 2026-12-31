"use strict";

const surface = document.querySelector("#graphics");
const context = surface.getContext("2d");
let graphicsOpen = false;

function resetGraphics() {
    graphicsOpen = false;
    surface.width = 320;
    surface.height = 320;
}

function paintGraphics(commands) {
    for (const [operation, ...args] of commands) {
        switch (operation) {
        case "width": surface.width = args[0]; break;
        case "height": surface.height = args[0]; break;
        case "fillStyle": context.fillStyle = args[0]; break;
        case "font": context.font = args[0]; break;
        case "beginPath": context.beginPath(); break;
        case "arc": if (args[2] >= 0) context.arc(...args); break;
        case "fill": context.fill(...args); break;
        case "fillRect": context.fillRect(...args); break;
        case "fillText": context.fillText(...args); break;
        }
    }
}

let activePointer = null;
function forwardTouch(event) {
    if (!worker || !graphicsOpen) return;
    if (event.type === "pointerdown") {
        if (activePointer !== null) return;
        activePointer = event.pointerId;
        surface.setPointerCapture(event.pointerId);
    }
    if (event.pointerId !== activePointer) return;
    const down = event.type === "pointerdown" || event.type === "pointermove";
    if (!down) activePointer = null;
    const area = surface.getBoundingClientRect();
    if (area.width === 0 || area.height === 0) return;
    const x = Math.min(surface.width, Math.max(0, (event.clientX - area.left) * surface.width / area.width));
    const y = Math.min(surface.height, Math.max(0, (event.clientY - area.top) * surface.height / area.height));
    worker.postMessage({ type: "touch", x, y, down });
}
for (const type of ["pointerdown", "pointermove", "pointerup", "pointercancel", "lostpointercapture"]) {
    surface.addEventListener(type, forwardTouch);
}
