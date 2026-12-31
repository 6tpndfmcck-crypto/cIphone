"use strict";

function wasiClockTimeGet(memory, clockID, timeOut) {
    const wasiSuccess = 0;
    const wasiFault = 21;
    const wasiInvalid = 28;
    const wasiNotSupported = 58;

    let milliseconds;
    switch (clockID) {
    case 0: milliseconds = Date.now(); break;        // CLOCK_REALTIME
    case 1: milliseconds = performance.now(); break; // CLOCK_MONOTONIC
    case 2:                                          // CLOCK_PROCESS_CPUTIME_ID
    case 3: return wasiNotSupported;                 // CLOCK_THREAD_CPUTIME_ID
    default: return wasiInvalid;
    }

    memory.check();
    const offset = timeOut >>> 0;
    if (offset + 8 > memory.buffer.byteLength) return wasiFault;

    const wholeMilliseconds = Math.trunc(milliseconds);
    const subMilliseconds = Math.trunc((milliseconds - wholeMilliseconds) * 1_000_000);
    const nanoseconds = BigInt(wholeMilliseconds) * 1_000_000n + BigInt(subMilliseconds);
    new DataView(memory.buffer).setBigUint64(offset, nanoseconds, true);
    return wasiSuccess;
}
