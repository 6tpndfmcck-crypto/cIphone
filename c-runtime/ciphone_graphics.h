#ifndef CIPHONE_GRAPHICS_H
#define CIPHONE_GRAPHICS_H

#include <stddef.h>
#include <string.h>

#ifdef __cplusplus
extern "C" {
#endif
void canvas_setWidth(int width);
void canvas_setHeight(int height);
void canvas_setFillStyle(const char *color, size_t length);
void canvas_fillRect(double x, double y, double width, double height);
void canvas_beginPath(void);
void canvas_arc(double x, double y, double radius, double start, double end, int anticlockwise);
void canvas_fill(int rule);
void canvas_setFont(const char *font, size_t length);
void canvas_fillText(const char *text, size_t length, double x, double y);
void canvas_requestAnimationFrame(void);
#ifdef __cplusplus
}
#endif

#define CIPHONE_FRAME_LOOP 0xC0C0A
#define CIPHONE_EXPORT __attribute__((visibility("default")))

static inline void graphics_open(int width, int height) {
    canvas_setWidth(width);
    canvas_setHeight(height);
}

static inline void graphics_color(const char *color) {
    canvas_setFillStyle(color, strlen(color));
}

static inline void graphics_rect(double x, double y, double width, double height) {
    canvas_fillRect(x, y, width, height);
}

static inline void graphics_circle(double x, double y, double radius) {
    canvas_beginPath();
    canvas_arc(x, y, radius, 0.0, 6.283185307179586, 0);
    canvas_fill(0);
}

static inline void graphics_text(const char *text, double x, double y) {
    canvas_fillText(text, strlen(text), x, y);
}

static inline void graphics_font(const char *font) {
    canvas_setFont(font, strlen(font));
}

/*
 * Animate by exporting void canvas_loop(double milliseconds), requesting a
 * frame in main, and returning CIPHONE_FRAME_LOOP. Request the following frame
 * from the callback to continue. Optionally export void ciphone_touch(
 * double x, double y, int down). Coordinates are in canvas pixels.
 * Use extern "C" on both callbacks in C++.
 */
#endif
