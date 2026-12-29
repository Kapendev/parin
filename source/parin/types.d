// ---
// Copyright 2026 Alexandros F. G. Kapretsos
// SPDX-License-Identifier: MIT
// Email: alexandroskapretsos@gmail.com
// Project: https://github.com/Kapendev/parin
// ---

/// Common parin types.
module parin.types;

import parin.joka.game;
import parin.joka.math;
import parin.joka.memory;
import parin.joka.types;

alias UpdateFunc = bool function(float dt); /// A function that is called every frame. Receives the delta time and returns true to stop.
alias CallFunc = void function();           /// A function that takes no arguments and returns nothing.
alias ResourceId = GenIndex;                /// An identifier for a resource.

// People. Are a resource. Money on the table. PEOPLE! ARE! THE FOUNDATION! OF WHAT! WE! ARE! BUILDING HERE!
version (WebAssembly) {
    enum defaultEngineResourceScaleDenominator = 2; /// The denominator used to scale down the default resource capacities. A value of 1 means no scaling.
} else {
    enum defaultEngineResourceScaleDenominator = 1; /// The denominator used to scale down the default resource capacities. A value of 1 means no scaling.
}

/// Alignment orientations.
enum Alignment : ubyte {
    left,   /// Align to the left.
    center, /// Align to the center.
    right,  /// Align to the right.
}

/// Texture filtering modes.
enum Filter : ubyte {
    nearest,   /// Nearest neighbor filtering (blocky).
    linear,    /// Bilinear filtering (smooth).
    trilinear, /// Trilinear filtering (smooth, even when scaled down a lot).
}

/// Texture wrapping modes.
enum Wrap : ubyte {
    clamp,  /// Clamps texture.
    repeat, /// Repeats texture.
}

/// Texture blending modes.
enum Blend : ubyte {
    alpha,      /// Standard alpha blending.
    additive,   /// Adds colors for light effects.
    multiplied, /// Multiplies colors for shadows.
    add,        /// Simply adds colors.
    sub,        /// Simply subtracts colors.
}

/// A limited set of keyboard keys.
enum Keyboard : ubyte {
    none,         /// Not a key.
    apostrophe,   /// The `'` key.
    comma,        /// The `,` key.
    minus,        /// The `-` key.
    period,       /// The `.` key.
    slash,        /// The `/` key.
    n0,           /// The 0 key.
    n1,           /// The 1 key.
    n2,           /// The 2 key.
    n3,           /// The 3 key.
    n4,           /// The 4 key.
    n5,           /// The 5 key.
    n6,           /// The 6 key.
    n7,           /// The 7 key.
    n8,           /// The 8 key.
    n9,           /// The 9 key.
    nn0,          /// The 0 key on the numpad.
    nn1,          /// The 1 key on the numpad.
    nn2,          /// The 2 key on the numpad.
    nn3,          /// The 3 key on the numpad.
    nn4,          /// The 4 key on the numpad.
    nn5,          /// The 5 key on the numpad.
    nn6,          /// The 6 key on the numpad.
    nn7,          /// The 7 key on the numpad.
    nn8,          /// The 8 key on the numpad.
    nn9,          /// The 9 key on the numpad.
    semicolon,    /// The `;` key.
    equal,        /// The `=` key.
    a,            /// The A key.
    b,            /// The B key.
    c,            /// The C key.
    d,            /// The D key.
    e,            /// The E key.
    f,            /// The F key.
    g,            /// The G key.
    h,            /// The H key.
    i,            /// The I key.
    j,            /// The J key.
    k,            /// The K key.
    l,            /// The L key.
    m,            /// The M key.
    n,            /// The N key.
    o,            /// The O key.
    p,            /// The P key.
    q,            /// The Q key.
    r,            /// The R key.
    s,            /// The S key.
    t,            /// The T key.
    u,            /// The U key.
    v,            /// The V key.
    w,            /// The W key.
    x,            /// The X key.
    y,            /// The Y key.
    z,            /// The Z key.
    bracketLeft,  /// The `[` key.
    bracketRight, /// The `]` key.
    backslash,    /// The `\` key.
    grave,        /// The `` ` `` key.
    space,        /// The space key.
    esc,          /// The escape key.
    enter,        /// The enter key.
    tab,          /// The tab key.
    backspace,    /// THe backspace key.
    insert,       /// The insert key.
    del,          /// The delete key.
    right,        /// The right arrow key.
    left,         /// The left arrow key.
    down,         /// The down arrow key.
    up,           /// The up arrow key.
    pageUp,       /// The page up key.
    pageDown,     /// The page down key.
    home,         /// The home key.
    end,          /// The end key.
    capsLock,     /// The caps lock key.
    scrollLock,   /// The scroll lock key.
    numLock,      /// The num lock key.
    printScreen,  /// The print screen key.
    pause,        /// The pause/break key.
    shift,        /// The left shift key.
    shiftRight,   /// The right shift key.
    ctrl,         /// The left control key.
    ctrlRight,    /// The right control key.
    alt,          /// The left alt key.
    altRight,     /// The right alt key.
    win,          /// The left windows/super/command key.
    winRight,     /// The right windows/super/command key.
    menu,         /// The menu key.
    f1,           /// The f1 key.
    f3,           /// The f3 key.
    f2,           /// The f2 key.
    f4,           /// The f4 key.
    f5,           /// The f5 key.
    f6,           /// The f6 key.
    f7,           /// The f7 key.
    f8,           /// The f8 key.
    f9,           /// The f9 key.
    f10,          /// The f10 key.
    f11,          /// The f11 key.
    f12,          /// The f12 key.
}

/// A limited set of mouse keys.
enum Mouse : ubyte {
    none,   /// Not a button.
    left,   /// The left mouse button.
    right,  /// The right mouse button.
    middle, /// The middle mouse button.
}

/// A limited set of gamepad buttons.
enum Gamepad : ubyte {
    none,   /// Not a button.
    left,   /// The left button.
    right,  /// The right button.
    up,     /// The up button.
    down,   /// The down button.
    y,      /// The Xbox y, PlayStation triangle and Nintendo x button.
    x,      /// The Xbox x, PlayStation square and Nintendo y button.
    a,      /// The Xbox a, PlayStation cross and Nintendo b button.
    b,      /// The Xbox b, PlayStation circle and Nintendo a button.
    lt,     /// The left trigger button.
    lb,     /// The left bumper button.
    lsb,    /// The left stick button.
    rt,     /// The right trigger button.
    rb,     /// The right bumper button.
    rsb,    /// The right stick button.
    back,   /// The back button.
    start,  /// The start button.
    middle, /// The middle button.
}

// @--
@safe nothrow @nogc:

/// Maps one logical action to gamepad and keyboard inputs.
struct InputBinding {
    Gamepad button;   /// The gamepad button.
    Keyboard[4] keys; /// The keyboard keys.

    // @--
    @safe nothrow @nogc:

    /// Sets the gamepad button and keys to the given values.
    this(Gamepad button, Keyboard[] keys...) {
        this.button = button;
        foreach (i, key; keys) this.keys[i] = key;
    }
}

/// A pixel buffer.
struct Surface {
    Rgba[] pixels; /// Pixel array.
    int width;     /// Width of the surface in pixels.
    int height;    /// Height of the surface in pixels.
    Filter filter; /// The texture filter mode used when this surface is uploaded to the GPU.
    Wrap wrap;     /// The texture wrap mode used when this surface is uploaded to the GPU.
    bool isOwning; /// A value indicating if the pixels must be freed with the `free` function.

    alias this = pixels;

    // @--
    @safe nothrow @nogc:

    /// Creates a new surface with the specified pixels, width, and height.
    this(Rgba[] pixels, int width, int height) {
        auto size = max(width * height, 0);
        if (size == 0) return;
        this.pixels = pixels;
        this.width = max(width, 0);
        this.height = max(height, 0);
    }

    /// Creates a new surface with the specified width, and height.
    this(int width, int height, IStr file = __FILE__, Sz line = __LINE__) {
        auto size = max(width * height, 0);
        if (size == 0) return;
        this.pixels = jokaMakeSlice!Rgba(size, file, line);
        this.width = max(width, 0);
        this.height = max(height, 0);
        this.isOwning = true;
    }

    /// Frees the memory if it is owning it and resets the state.
    @trusted
    void free(IStr file = __FILE__, Sz line = __LINE__) {
        if (isOwning) jokaFree(pixels.ptr);
        this = Surface();
    }

    /// Changes the size of the surface. Pixels keep their position and new pixels are blank.
    /// The surface owns its pixels after this. Returns true on failure.
    @trusted
    bool resize(int newWidth, int newHeight, IStr file = __FILE__, Sz line = __LINE__) {
        if (newWidth == width && newHeight == height) return false;
        auto result = Surface(newWidth, newHeight, file, line);
        if (newWidth > 0 && newHeight > 0 && result.pixels.ptr == null) return true;
        result.filter = filter;
        result.wrap = wrap;
        result.blit(this, Rect(width, height), Vec2());
        if (isOwning) jokaFree(pixels.ptr, 0, file, line);
        this = result;
        return false;
    }

    /// Fills a part of the surface with a single color.
    void fillRect(Rect area, Rgba color) {
        auto left = max(cast(int) floor(area.position.x), 0);
        auto top = max(cast(int) floor(area.position.y), 0);
        auto right = min(cast(int) floor(area.position.x + area.size.x), width);
        auto bottom = min(cast(int) floor(area.position.y + area.size.y), height);
        if (left >= right) return;
        foreach (y; top .. bottom) pixels[y * width + left .. y * width + right] = color;
    }

    /// Draws a line with the given thickness.
    void fillLine(Line area, Rgba color, float thickness = 9.0) {
        if (thickness <= 0.0) return;
        // Thick lines fill the pixels with a center that is inside the rectangle around the line.
        if (thickness > 1.0) {
            auto direction = area.b - area.a;
            auto lengthSquared = direction.x * direction.x + direction.y * direction.y;
            if (lengthSquared == 0.0) return;

            auto length = sqrt(lengthSquared);
            auto half = thickness * 0.5;
            auto left = max(cast(int) floor(min(area.a.x, area.b.x) - half), 0);
            auto top = max(cast(int) floor(min(area.a.y, area.b.y) - half), 0);
            auto right = min(cast(int) ceil(max(area.a.x, area.b.x) + half), width);
            auto bottom = min(cast(int) ceil(max(area.a.y, area.b.y) + half), height);
            foreach (y; top .. bottom) {
                foreach (x; left .. right) {
                    auto offset = Vec2(x + 0.5, y + 0.5) - area.a;
                    auto along = offset.x * direction.x + offset.y * direction.y;
                    auto side = (offset.x * direction.y - offset.y * direction.x) / length;
                    if (along >= 0.0 && along <= lengthSquared && side >= -half && side < half) pixels[y * width + x] = color;
                }
            }
            return;
        }

        auto startX = cast(int) floor(area.a.x);
        auto startY = cast(int) floor(area.a.y);
        auto distanceX = cast(long) floor(area.b.x) - startX;
        auto distanceY = cast(long) floor(area.b.y) - startY;
        auto isWide = (distanceX < 0 ? -distanceX : distanceX) >= (distanceY < 0 ? -distanceY : distanceY);
        // The long side gets one pixel per step, so only the steps inside the surface are visited.
        long start = isWide ? startX : startY;
        long distance = isWide ? distanceX : distanceY;
        auto slope = distance ? cast(double) (isWide ? distanceY : distanceX) / distance : 0.0;
        auto first = max(min(start, start + distance), 0L);
        auto last = min(max(start, start + distance), (isWide ? width : height) - 1L);
        foreach (i; first .. last + 1) {
            auto other = cast(long) floor64((isWide ? startY : startX) + (i - start) * slope + 0.5);
            auto x = isWide ? i : other;
            auto y = isWide ? other : i;
            if (x >= 0 && y >= 0 && x < width && y < height) pixels[cast(Sz) (y * width + x)] = color;
        }
    }

    /// Copies a surface onto this one. Fully transparent pixels are skipped.
    void blit(Surface source, Vec2 position) {
        blit(source, Rect(source.width, source.height), position);
    }

    /// Copies a part of a surface onto this one. Fully transparent pixels are skipped.
    @trusted
    void blit(Surface source, Rect area, Vec2 position) {
        auto sourceX = cast(int) floor(area.position.x);
        auto sourceY = cast(int) floor(area.position.y);
        auto targetX = cast(int) floor(position.x);
        auto targetY = cast(int) floor(position.y);
        // The first and last column and row of the area that are inside both surfaces.
        auto left = max(max(-sourceX, -targetX), 0);
        auto top = max(max(-sourceY, -targetY), 0);
        auto right = min(min(cast(int) floor(area.size.x), source.width - sourceX), width - targetX);
        auto bottom = min(min(cast(int) floor(area.size.y), source.height - sourceY), height - targetY);
        if (left >= right || top >= bottom) return;

        // NOTE: Copying a surface onto itself has to start from the end when moving pixels forward.
        auto isBackwards = pixels.ptr == source.pixels.ptr && (targetY > sourceY || (targetY == sourceY && targetX > sourceX));
        foreach (j; 0 .. bottom - top) {
            auto y = isBackwards ? bottom - 1 - j : top + j;
            foreach (i; 0 .. right - left) {
                auto x = isBackwards ? right - 1 - i : left + i;
                auto pixel = source.pixels[(sourceY + y) * source.width + sourceX + x];
                if (pixel.a) pixels[(targetY + y) * width + targetX + x] = pixel;
            }
        }
    }

    // @--
    pragma(inline, true):

    /// Returns the size of the surface as a vector.
    Vec2 size() {
        return Vec2(width, height);
    }

    /// Returns the number of bytes per row of pixels.
    int pitch() {
        return cast(int) (width * Rgba.sizeof);
    }

    /// Fills the entire surface with a single color.
    void fill(Rgba color) {
        foreach (ref pixel; pixels) pixel = color;
    }
}

// Font glyph info.
struct GlyphInfo {
    int value;    // Character value.
    IVec2 offset; // Character offset when drawing.
    int advanceX; // Character advance position X.
    IRect rect;   // Character rectangle.
}

/// Options for configuring drawing parameters.
struct DrawOptions {
    Vec2 origin    = Vec2(0.0f);   /// The origin point of the drawn object. This value can be used to force a specific origin.
    Vec2 scale     = Vec2(1.0f);   /// The scale of the drawn object.
    float rotation = 0.0f;         /// The rotation of the drawn object, in degrees.
    Rgba color     = white;        /// The color of the drawn object, in RGBA.
    Hook hook      = Hook.topLeft; /// A value representing the origin point of the drawn object when origin is zero.
    Flip flip      = Flip.none;    /// A value representing flipping orientations.
    ubyte layer    = 0;            /// A value that can be used by depth sorting functions.

    // @--
    @safe nothrow @nogc:

    /// Sets the rotation to the given value.
    this(float rotation, Hook hook = Hook.topLeft, ubyte layer = 0) {
        this.rotation = rotation;
        this.hook = hook;
        this.layer = layer;
    }

    /// Sets the scale to the given value.
    this(Vec2 scale, Hook hook = Hook.topLeft, ubyte layer = 0) {
        this.scale = scale;
        this.hook = hook;
        this.layer = layer;
    }

    /// Sets the color to the given value.
    this(Rgba color, Hook hook = Hook.topLeft, ubyte layer = 0) {
        this.color = color;
        this.hook = hook;
        this.layer = layer;
    }

    /// Sets the flip to the given value.
    this(Flip flip, Hook hook = Hook.topLeft, ubyte layer = 0) {
        this.flip = flip;
        this.hook = hook;
        this.layer = layer;
    }

    /// Sets the hook to the given value.
    this(Hook hook, ubyte layer = 0) {
        this.hook = hook;
        this.layer = layer;
    }
}

/// Options for configuring extra drawing parameters for text.
struct TextOptions {
    float visibilityRatio  = 1.0f;           /// Controls the visibility ratio of the text when visibilityCount is zero, where 0.0 means fully hidden and 1.0 means fully visible.
    int alignmentWidth     = 0;              /// The width of the aligned text. It is used as a hint and is not enforced.
    ushort visibilityCount = 0;              /// Controls the visibility count of the text. This value can be used to force a specific character count.
    Alignment alignment    = Alignment.left; /// A value represeting alignment orientations.
    bool isRightToLeft     = false;          /// Indicates whether the content of the text flows in a right-to-left direction.

    // @--
    @safe nothrow @nogc:

    /// Sets the visibility ratio to the given value.
    this(float visibilityRatio) {
        this.visibilityRatio = visibilityRatio;
    }

    /// Sets the alignment (and its width) to the given value(s).
    this(Alignment alignment, int alignmentWidth = 0) {
        this.alignment = alignment;
        this.alignmentWidth = alignmentWidth;
    }
}

/// A camera.
struct Camera {
    Vec2 position;              /// The position of the camera.
    Vec2 offset;                /// The offset of the view area of the camera.
    Maybe!Vec2 target;          /// The target position of the camera. Used by the `followTarget*` functions.
    float rotation = 0.0f;      /// The rotation angle of the camera, in degrees.
    float scale = 1.0f;         /// The zoom level of the camera.
    bool isCentered;            /// Determines if the camera's origin is at the center instead of the top left.
    bool isAttached;            /// Indicates whether the camera is currently in use.
    Vec2 shakeOffset;           /// The current shake offset. Set by `updateShake`.
    float shakeStrength = 0.0f; /// The largest shake offset of the current shake, in pixels.
    float shakeTime = 0.0f;     /// The time left for the current shake, in seconds.
    float shakeDuration = 0.0f; /// The total time of the current shake, in seconds.

    // @--
    @safe nothrow @nogc:

    /// Creates a camera with a position.
    this(Vec2 position, bool isCentered = false) {
        this.position = position;
        this.isCentered = isCentered;
    }

    /// Creates a camera with a x and y value.
    this(float x, float y, bool isCentered = false) {
        this(Vec2(x, y), isCentered);
    }

    /// The X position of the camera.
    @trusted
    ref float x() {
        return position.x;
    }

    /// The Y position of the camera.
    @trusted
    ref float y() {
        return position.y;
    }

    /// The sum of the position, the offset, and the shake offset of the camera.
    Vec2 sum() {
        return position + offset + shakeOffset;
    }

    /// Returns true if the camera is shaking.
    bool isShaking() {
        return shakeTime > 0.0f;
    }

    /// Starts a shake that fades out over the given duration.
    /// A weaker shake does not replace a stronger one that is still running.
    void shake(float strength, float duration) {
        if (isShaking && shakeStrength * (shakeTime / shakeDuration) > strength) return;
        shakeStrength = strength;
        shakeTime = duration;
        shakeDuration = duration;
    }

    /// Updates the shake offset. Call it once every frame, like the `follow*` functions.
    void updateShake(float dt) {
        if (!isShaking) {
            shakeOffset = Vec2();
            return;
        }
        shakeTime = max(shakeTime - dt, 0.0f);
        // Two sine waves with different speeds give a shake that looks random but stays smooth.
        auto elapsedTime = shakeDuration - shakeTime;
        auto amount = shakeStrength * (shakeTime / shakeDuration);
        shakeOffset = Vec2(sin(elapsedTime * 37.0f), sin(elapsedTime * 53.0f + 1.3f)) * Vec2(amount);
    }

    /// Returns the current hook associated with the camera.
    Hook hook() {
        return isCentered ? Hook.center : Hook.topLeft;
    }

    /// Returns the origin of the camera.
    Vec2 origin(Vec2 canvasSize) {
        return Rect(canvasSize / Vec2(scale)).origin(hook);
    }

    /// Returns the area covered by the camera.
    Rect area(Vec2 canvasSize) {
        return Rect(sum, canvasSize / Vec2(scale)).area(hook);
    }

    /// Returns the top left point of the camera.
    Vec2 topLeftPoint(Vec2 canvasSize) {
        return area(canvasSize).topLeftPoint;
    }

    /// Returns the top point of the camera.
    Vec2 topPoint(Vec2 canvasSize) {
        return area(canvasSize).topPoint;
    }

    /// Returns the top right point of the camera.
    Vec2 topRightPoint(Vec2 canvasSize) {
        return area(canvasSize).topRightPoint;
    }

    /// Returns the left point of the camera.
    Vec2 leftPoint(Vec2 canvasSize) {
        return area(canvasSize).leftPoint;
    }

    /// Returns the center point of the camera.
    Vec2 centerPoint(Vec2 canvasSize) {
        return area(canvasSize).centerPoint;
    }

    /// Returns the right point of the camera.
    Vec2 rightPoint(Vec2 canvasSize) {
        return area(canvasSize).rightPoint;
    }

    /// Returns the bottom left point of the camera.
    Vec2 bottomLeftPoint(Vec2 canvasSize) {
        return area(canvasSize).bottomLeftPoint;
    }

    /// Returns the bottom point of the camera.
    Vec2 bottomPoint(Vec2 canvasSize) {
        return area(canvasSize).bottomPoint;
    }

    /// Returns the bottom right point of the camera.
    Vec2 bottomRightPoint(Vec2 canvasSize) {
        return area(canvasSize).bottomRightPoint;
    }

    /// Floors the position and offset of the camera.
    void floor() {
        position = position.floor();
        offset = offset.floor();
        shakeOffset = shakeOffset.floor();
    }

    /// Ceils the position and offset of the camera.
    void ceil() {
        position = position.ceil();
        offset = offset.ceil();
        shakeOffset = shakeOffset.ceil();
    }

    /// Rounds the position and offset of the camera.
    void round() {
        position = position.round();
        offset = offset.round();
        shakeOffset = shakeOffset.round();
    }

    /// Moves the camera to follow the target position at the specified speed.
    void followPosition(Vec2 target, float delta) {
        position = position.moveTo(target, Vec2(delta));
    }

    /// Moves the camera to follow the target position with gradual slowdown.
    void followPositionWithSlowdown(Vec2 target, float delta, float slowdown) {
        position = position.moveToWithSlowdown(target, Vec2(delta), slowdown);
    }

    /// Adjusts the camera’s zoom level to follow the target value at the specified speed.
    void followScale(float target, float delta) {
        scale = scale.moveTo(target, delta);
    }

    /// Adjusts the camera’s zoom level to follow the target value with gradual slowdown.
    void followScaleWithSlowdown(float target, float delta, float slowdown) {
        scale = scale.moveToWithSlowdown(target, delta, slowdown);
    }

    /// Moves the camera to follow the target position at the specified speed.
    void followTarget(float delta) {
        if (target.isSome) position = position.moveTo(target.xx, Vec2(delta));
    }

    /// Moves the camera to follow the target position with gradual slowdown.
    void followTargetWithSlowdown(float delta, float slowdown) {
        if (target.isSome) position = position.moveToWithSlowdown(target.xx, Vec2(delta), slowdown);
    }
}

/// Represents a scheduled task with interval, repeat count, and callback function.
struct Task {
    float interval = 0.0f; /// The interval of the task, in seconds.
    float time = 0.0f;     /// The current time of the task.
    UpdateFunc func;       /// The callback function of the task.
    int count;             /// Number of times the task will run, with -1 indicating it runs forever.

    /// Updates the task, similar to the main update function.
    @trusted
    bool update(float dt) {
        if (count == 0) return true;
        time += dt;
        if (time >= interval) {
            auto status = func(interval);
            time -= interval;
            if (count > 0) {
                count -= 1;
                if (count == 0) return true;
            }
            if (status) return true;
        }
        return false;
    }
}

// Surface test.
unittest {
    enum red = Rgba(255, 0, 0);
    enum green = Rgba(0, 255, 0);

    auto surface = Surface(8, 6);
    static Sz count(ref Surface surface, Rgba color) {
        Sz result;
        foreach (pixel; surface.pixels) result += pixel == color;
        return result;
    }

    surface.fillRect(Rect(2, 1, 3, 2), red);
    assert(count(surface, red) == 6);
    assert(surface.pixels[1 * 8 + 2] == red && surface.pixels[2 * 8 + 4] == red);
    surface.fill(Rgba());
    surface.fillRect(Rect(-2, -2, 100, 3), red);
    assert(count(surface, red) == 8);
    surface.fillRect(Rect(20, 0, 4, 4), green);
    surface.fillRect(Rect(2, 2, -4, 4), green);
    assert(count(surface, green) == 0);

    surface.fill(Rgba());
    surface.fillLine(Line(0, 0, 5, 5), red, 1);
    assert(count(surface, red) == 6);
    foreach (i; 0 .. 6) assert(surface.pixels[i * 8 + i] == red);
    surface.fill(Rgba());
    surface.fillLine(Line(7, 2, 0, 2), red, 1);
    assert(count(surface, red) == 8);
    surface.fill(Rgba());
    surface.fillLine(Line(3, -4, 3, 40), red, 1);
    assert(count(surface, red) == 6);
    surface.fill(Rgba());
    surface.fillLine(Line(1, 1, 1, 1), red, 1);
    assert(count(surface, red) == 1);

    surface.fill(Rgba());
    surface.fillLine(Line(0, 3, 8, 3), red, 2);
    assert(count(surface, red) == 16);
    assert(surface.pixels[2 * 8] == red && surface.pixels[3 * 8 + 7] == red);
    surface.fill(Rgba());
    surface.fillLine(Line(4, 1, 4, 5), red, 3);
    assert(count(surface, red) == 12);
    surface.fill(Rgba());
    surface.fillLine(Line(-10, 3, 20, 3), red);
    assert(count(surface, red) == 48);
    surface.fill(Rgba());
    surface.fillLine(Line(0, 0, 8, 6), red, 2);
    assert(surface.pixels[0] == red && surface.pixels[$ - 1] == red);
    assert(surface.pixels[7] != red && surface.pixels[5 * 8] != red);
    surface.fill(Rgba());
    surface.fillLine(Line(2, 2, 2, 2), red, 4);
    surface.fillLine(Line(0, 0, 8, 6), red, 0);
    assert(count(surface, red) == 0);

    auto source = Surface(2, 2);
    source.pixels[0] = red;
    source.pixels[3] = green;
    surface.fill(Rgba(1, 2, 3));
    surface.blit(source, Vec2(1, 1));
    assert(surface.pixels[1 * 8 + 1] == red && surface.pixels[2 * 8 + 2] == green);
    assert(count(surface, Rgba(1, 2, 3)) == 46);
    surface.fill(Rgba());
    surface.blit(source, Vec2(-1, -1));
    assert(count(surface, green) == 1 && surface.pixels[0] == green);
    surface.fill(Rgba());
    surface.blit(source, Vec2(7, 5));
    assert(count(surface, red) == 1 && surface.pixels[$ - 1] == red);
    surface.fill(Rgba());
    surface.blit(source, Rect(1, 1, 5, 5), Vec2(3, 3));
    assert(count(surface, green) == 1 && surface.pixels[3 * 8 + 3] == green);
    surface.blit(source, Vec2(100, 100));
    surface.blit(Surface(), Vec2());
    assert(count(surface, green) == 1 && count(surface, red) == 0);

    surface.fill(Rgba());
    surface.fillLine(Line(0, 0, 1_000_000_000, 0), red, 1);
    assert(count(surface, red) == 8);
    surface.fill(Rgba());
    surface.fillLine(Line(-1_000_000_000, -1_000_000_000, 1_000_000_000, 1_000_000_000), red, 1);
    assert(count(surface, red) == 6 && surface.pixels[5 * 8 + 5] == red);
    surface.fill(Rgba());
    surface.fillLine(Line(5, 5, 0, 0), red, 1);
    assert(count(surface, red) == 6);

    // Onto itself.
    surface.fill(Rgba());
    surface.fillRect(Rect(0, 0, 2, 1), red);
    surface.pixels[2] = green;
    surface.blit(surface, Rect(0, 0, 3, 1), Vec2(1, 0));
    assert(surface.pixels[1] == red && surface.pixels[2] == red && surface.pixels[3] == green);

    surface.fill(Rgba());
    surface.pixels[1 * 8 + 2] = red;
    surface.filter = Filter.linear;
    assert(!surface.resize(12, 9));
    assert(surface.width == 12 && surface.height == 9 && surface.length == 108);
    assert(surface.filter == Filter.linear);
    assert(surface.pixels[1 * 12 + 2] == red && count(surface, red) == 1 && count(surface, Rgba()) == 107);
    assert(!surface.resize(3, 2));
    assert(surface.pixels[1 * 3 + 2] == red && surface.length == 6);
    assert(!surface.resize(0, 0));
    assert(surface.length == 0 && surface.width == 0 && surface.filter == Filter.linear);
    assert(!surface.resize(2, 2));
    assert(surface.isOwning && count(surface, Rgba()) == 4);

    // A surface that does not own its pixels leaves them as they are.
    Rgba[4] buffer = red;
    auto borrowed = Surface(buffer[], 2, 2);
    assert(!borrowed.resize(3, 3));
    assert(borrowed.isOwning && borrowed.pixels.ptr != buffer.ptr && buffer[0] == red);

    borrowed.free();
    source.free();
    surface.free();
}
