/// This example shows how the scheduling system works.

import parin;

LStr text;

// A function (task) that will run every N seconds.
bool updateText(float dt) {
    text.append("!");
    return false;
}

void ready() {
    lockResolution(320, 180);
    text.append("GNU!");
    // Repeat this function every 0.5 seconds.
    repeatTask(&updateText, 0.5);
}

bool update(float dt) {
    drawText(text[], Vec2(8));
    return false;
}

mixin runGame!(ready, update, null);
