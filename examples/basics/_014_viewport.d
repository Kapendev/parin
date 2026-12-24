/// This example shows how to use the viewport structure of Parin.

import parin;

auto viewport = ViewportId();

void ready() {
    // Create a viewport with a black background.
    viewport = loadViewport(resolutionWidth / 2, resolutionHeight / 2, black);
}

bool update(float dt) {
    // Resize the viewport when the window is resized.
    if (isWindowResized) viewport.resize(resolutionWidth / 2, resolutionHeight / 2);
    auto viewportCenter = viewport.size * 0.5;
    auto viewportMousePosition = mouse - Rect(resolution * 0.5, viewport.size).centerArea.position;
    // Draw the mouse position inside the viewport.
    // This can also be done with the `attach` and `detach` functions.
    with (Attached(viewport)) {
        drawVec2(viewportCenter, white, 70);
        drawVec2(viewportMousePosition, white, 70);
    }
    // Draw the viewport and other things inside the window.
    drawViewport(viewport, resolution * 0.5, DrawOptions(Hook.center));
    drawText("Move the mouse inside the box and resize the window.", Vec2(12), DrawOptions(Vec2(3)));
    return false;
}

mixin runGame!(ready, update, null);
