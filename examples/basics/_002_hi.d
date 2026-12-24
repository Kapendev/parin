/// This example serves as a classic hello world program.
/// The goal here compared to `_001_hello.d` is
/// to keep the example as compact as possible.

import parin;

bool update(float dt) {
    // The `lockResolution` call does nothing if target == current resolution.
    lockResolution(320, 180);
    drawText("Hello world!", Vec2(8));
    return false;
}

// There is also a `runDemo` mixin.
// Example: `mixin runDemo!update`
mixin runGame!(null, update, null);
