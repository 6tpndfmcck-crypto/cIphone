#include <ciphone_graphics.h>

static double touch_x = 160;
static double touch_y = 160;
static int touching;

CIPHONE_EXPORT void ciphone_touch(double x, double y, int down) {
    touch_x = x;
    touch_y = y;
    touching = down;
}

CIPHONE_EXPORT void canvas_loop(double milliseconds) {
    double phase = (unsigned)(milliseconds / 12.0) % 500;
    double x = touching ? touch_x : 35 + (phase < 250 ? phase : 500 - phase);
    double y = touching ? touch_y : 160;

    graphics_color("#141b2b");
    graphics_rect(0, 0, 320, 320);
    graphics_color(touching ? "#ffb85c" : "#53dcca");
    graphics_circle(x, y, 22);
    graphics_color("#eaf0ff");
    graphics_font("14px monospace");
    graphics_text("Touch to move the ball", 20, 290);
    canvas_requestAnimationFrame();
}

int main(void) {
    graphics_open(320, 320);
    canvas_requestAnimationFrame();
    return CIPHONE_FRAME_LOOP;
}
