// ---
// Copyright 2026 Alexandros F. G. Kapretsos
// SPDX-License-Identifier: MIT
// Email: alexandroskapretsos@gmail.com
// Project: https://github.com/Kapendev/parin
// ---

// The web backend. It uses WebGL2 and needs the JavaScript functions of the `web` package.

module parin.backend.web;

version (WebAssembly):

import parin.backend.png;
import parin.backend.ttf;
import parin.joka.io;
import parin.joka.math;
import parin.joka.memory;
import parin.joka.types;
import parin.types;

version (WASI) {
    import ldc.attributes;
} else {
    struct llvmAttr {
        immutable(char)[] a, b;
    }
}

__gshared BackendState* _backendState;

version (D_BetterC) {} else {
    extern(C) nothrow @nogc int rt_init();
    extern(C) nothrow @nogc int rt_term();
}

// ---------- Config
version (WASI) {
    enum defaultBackendResourcesCapacity = 256;
} else {
    enum defaultBackendResourcesCapacity = 2048;
}

enum defaultBackendMaxVoiceCount = 32;
enum defaultBackendMinStreamDuration = 1.0f;
enum defaultBackendMaxQuadCount = 4096; // Has to match the index buffer in `index.html`.
enum defaultBackendMaxDroppedPathCount = 64;
enum defaultBackendSurfaceAtlasSide = 512;
enum defaultBackendSurfaceAtlasStart = 32; // Surfaces in a row before the atlas is used.
// ----------

alias BasicContainer(T)  = FixedList!(T, defaultBackendResourcesCapacity);
alias SparseContainer(T) = FixedList!(SparseListItem!T, defaultBackendResourcesCapacity);
alias GenData            = BasicContainer!(Gen);
alias TexturesData       = SparseList!(WebTexture, SparseContainer!(WebTexture));
alias FontsData          = SparseList!(WebFont, SparseContainer!(WebFont));
alias SoundsData         = SparseList!(WebSound, SparseContainer!(WebSound));
alias ViewportsData      = SparseList!(WebViewport, SparseContainer!(WebViewport));

enum _WebEventType : int {
    none,
    keyDown,
    keyUp,
    rune,
    mouseDown,
    mouseUp,
    mouseMove,
    wheel,
    resize,
}

enum _webDownFlag     = 1;
enum _webPressedFlag  = 2;
enum _webReleasedFlag = 4;

struct _WebEvent {
    _WebEventType type;
    int code;
    float x;
    float y;
}

struct WebVertex {
    float x;
    float y;
    float u;
    float v;
    Rgba color;
}

struct WebMatrix {
    float a = 1.0f;
    float b = 0.0f;
    float c = 0.0f;
    float d = 1.0f;
    float x = 0.0f;
    float y = 0.0f;

    // @--
    @safe nothrow @nogc:

    Vec2 apply(Vec2 point) {
        return Vec2(a * point.x + c * point.y + x, b * point.x + d * point.y + y);
    }

    Vec2 applyInverse(Vec2 point) {
        auto determinant = a * d - b * c;
        if (determinant == 0.0f) return Vec2();
        auto px = point.x - x;
        auto py = point.y - y;
        return Vec2((d * px - c * py) / determinant, (a * py - b * px) / determinant);
    }

    void translate(float tx, float ty) {
        x += a * tx + c * ty;
        y += b * tx + d * ty;
    }

    void rotate(float degrees) {
        auto s = sin(degrees * _webRadians);
        auto k = cos(degrees * _webRadians);
        auto old = this;
        a = old.a * k + old.c * s;
        b = old.b * k + old.d * s;
        c = old.c * k - old.a * s;
        d = old.d * k - old.b * s;
    }

    void scale(float sx, float sy) {
        a *= sx;
        b *= sx;
        c *= sy;
        d *= sy;
    }
}

enum _webRadians = 0.01745329251994329577f;

struct WebTexture {
    int handle;
    int width;
    int height;
    Filter filter;
    Wrap wrap;
    bool hasMipmaps;
}

struct WebFont {
    WebTexture texture;
    GlyphInfo[] glyphs;
    int size;
    int runeSpacing;
    int lineSpacing;
}

/// A web sound. The fields have the same meaning as the ones of the raylib backend.
struct WebSound {
    int buffer;
    int voice;
    float duration = 0.0f;
    float volume = 1.0f;
    float pan = 0.5f;
    float pitch = 1.0f;
    float pitchVariance = 1.0f;
    float pitchVarianceBase = 1.0f;
    bool canRepeat;
    bool isActive;
    bool isPaused;
    bool canSeek;
    float time = 0.0f;
    bool canStopAfterFade;
    float fadeStart = 0.0f;
    float fadeTarget = 0.0f;
    float fadeTime = 0.0f;
    float fadeDuration = 0.0f;
}

struct WebVoice {
    ResourceId owner;
    int voice;
}

struct WebViewport {
    WebTexture texture;
    int framebuffer;
    Rgba color;
    bool isAttached;
    Blend blend;
    bool isFirstUse = true;
}

struct BackendState {
    GenList!(TexturesData.Item.Item, TexturesData, GenData) textures;
    GenList!(FontsData.Item.Item, FontsData, GenData) fonts;
    GenList!(SoundsData.Item.Item, SoundsData, GenData) sounds;
    GenList!(ViewportsData.Item.Item, ViewportsData, GenData) viewports;
    StaticArray!(WebVoice, defaultBackendMaxVoiceCount) voices;
    Sz voiceCursor;
    float masterVolume = 1.0f;

    // Drawing
    WebVertex* vertices;
    Sz vertexCount;
    int batchTexture;
    int whiteTexture;
    WebTexture surfaceTexture;
    WebTexture surfaceAtlas; // For many surfaces drawn one after another.
    int surfaceRunLength;
    IVec2 surfaceCursor;
    int surfaceRowHeight;
    List!Rgba surfacePixels; // A copy of the atlas.
    IVec2 surfaceDirtyStart; // The part of the copy that has to be uploaded.
    IVec2 surfaceDirtyEnd;
    WebMatrix matrix;
    FixedList!(WebMatrix, 32) matrixStack;
    int targetFramebuffer;
    int targetWidth;
    int targetHeight;

    // Scratch buffers. They are reused because `free` does nothing on the web.
    LStr fileBuffer;
    List!Rgba pixelBuffer;

    // Input
    StaticArray!(ubyte, Keyboard.max + 1) keys;
    StaticArray!(ubyte, Mouse.max + 1) buttons;
    StaticArray!(uint, 4) gamepads;
    StaticArray!(uint, 4) previousGamepads;
    FixedList!(Keyboard, 16) keyQueue;
    FixedList!(dchar, 16) runeQueue;
    Vec2 mouseBuffer;
    Vec2 previousMouse;
    float wheel = 0.0f;
    bool isCursorVisible = true;
    bool isResized;
    FixedList!(IStr, defaultBackendMaxDroppedPathCount) droppedPaths;
    StaticArray!(char, 4096) droppedPathsData;

    // Time
    uint elapsedTicks;
    int fpsMax;
    bool vsync;
    float frameTime = 0.0f;
    float frameDebt = 0.0f;
    float frameTimeSum = 0.0f;
    float fps = 0.0f;
    double startTime = 0.0;
    ulong randomState = 1;
}

// ---------- JavaScript Functions
@safe nothrow @nogc
llvmAttr _importName(immutable(char)[] name) {
    return llvmAttr("wasm-import-name", name);
}

extern(C) @system nothrow @nogc @llvmAttr("wasm-import-module", "parin") {
    @_importName("_webOpenWindow")
    void _webOpenWindow(int width, int height, const(char)* title, Sz titleLength);
    @_importName("_webWindowWidth")
    int _webWindowWidth();
    @_importName("_webWindowHeight")
    int _webWindowHeight();
    @_importName("_webScreenWidth")
    int _webScreenWidth();
    @_importName("_webScreenHeight")
    int _webScreenHeight();
    @_importName("_webSetTitle")
    void _webSetTitle(const(char)* title, Sz length);
    @_importName("_webSetIsCursorVisible")
    void _webSetIsCursorVisible(int value);
    @_importName("_webOpenUrl")
    void _webOpenUrl(const(char)* url, Sz length);
    @_importName("_webTime")
    double _webTime();

    @_importName("_webPollEvent")
    int _webPollEvent(_WebEvent* event);
    @_importName("_webGamepad")
    uint _webGamepad(int id);
    @_importName("_webDroppedCount")
    int _webDroppedCount();
    @_importName("_webDroppedPath")
    Sz _webDroppedPath(int index, char* buffer, Sz capacity);
    @_importName("_webClearDropped")
    void _webClearDropped();

    @_importName("_webCreateTexture")
    int _webCreateTexture();
    @_importName("_webTextureImage")
    void _webTextureImage(int texture, int width, int height, const(Rgba)* pixels, int rowLength);
    @_importName("_webTextureRegion")
    void _webTextureRegion(int texture, int x, int y, int width, int height, const(Rgba)* pixels, int rowLength);
    @_importName("_webTextureSettings")
    void _webTextureSettings(int texture, int filter, int wrap, int hasMipmaps);
    @_importName("_webGenerateMipmaps")
    void _webGenerateMipmaps(int texture);
    @_importName("_webFreeTexture")
    void _webFreeTexture(int texture);
    @_importName("_webCreateFramebuffer")
    int _webCreateFramebuffer(int texture);
    @_importName("_webFreeFramebuffer")
    void _webFreeFramebuffer(int framebuffer);
    @_importName("_webBindFramebuffer")
    void _webBindFramebuffer(int framebuffer, int width, int height);
    @_importName("_webDraw")
    void _webDraw(const(WebVertex)* vertices, Sz vertexCount, int texture);
    @_importName("_webClear")
    void _webClear(int r, int g, int b, int a);
    @_importName("_webBlend")
    void _webBlend(int mode);
    @_importName("_webScissor")
    void _webScissor(int isEnabled, int x, int y, int width, int height);
    @_importName("_webReadPixels")
    void _webReadPixels(int width, int height, Rgba* pixels);

    @_importName("_webLoadSound")
    int _webLoadSound(const(char)* path, Sz length);
    @_importName("_webSoundDuration")
    float _webSoundDuration(int buffer);
    @_importName("_webPlayVoice")
    int _webPlayVoice(int buffer, float offset, float volume, float pan, float pitch);
    @_importName("_webSetVoiceLoop")
    void _webSetVoiceLoop(int voice, int isLooping);
    @_importName("_webUpdateVoice")
    void _webUpdateVoice(int voice, float volume, float pan, float pitch);
    @_importName("_webStopVoice")
    void _webStopVoice(int voice);
    @_importName("_webPauseVoice")
    void _webPauseVoice(int voice);
    @_importName("_webResumeVoice")
    void _webResumeVoice(int voice);
    @_importName("_webIsVoicePlaying")
    int _webIsVoicePlaying(int voice);
    @_importName("_webVoiceTime")
    float _webVoiceTime(int voice);
    @_importName("_webSetMasterVolume")
    void _webSetMasterVolume(float value);
}

// Returns false if the frame should be skipped because of the FPS limit.
bool _isFrameReady(float dt) {
    _backendState.frameTimeSum += dt;
    if (_backendState.fpsMax > 0) {
        auto period = 1.0f / _backendState.fpsMax;
        _backendState.frameDebt += dt;
        if (_backendState.frameDebt < period - 0.001f) return false;
        _backendState.frameDebt -= period;
        if (_backendState.frameDebt > period) _backendState.frameDebt = 0.0f;
    }
    _backendState.frameTime = _backendState.frameTimeSum;
    _backendState.frameTimeSum = 0.0f;
    if (_backendState.frameTime > 0.0f) {
        auto current = 1.0f / _backendState.frameTime;
        _backendState.fps = _backendState.fps > 0.0f ? _backendState.fps * 0.9f + current * 0.1f : current;
    }
    return true;
}

/// Updates the window every frame with the given function.
/// The close function is called after the given function returns true.
/// On the web this returns immediately and the browser does the looping.
void updateWindow(alias updateWindowLoop, alias closeFunc)() {
    version (WASI) {
        // NOTE: Keeps the D runtime alive, because `main` returns before the first frame.
        version (D_BetterC) {} else rt_init();

        static extern(C) @llvmAttr("wasm-export-name", "_update") bool _update(float dt) {
            if (!_isFrameReady(dt)) return false;
            if (!updateWindowLoop) return false;
            closeFunc();
            version (D_BetterC) {} else rt_term();
            return true;
        }
    } else {
        while (true) if (updateWindowLoop) break;
        closeFunc();
    }
}

// @--
@trusted nothrow @nogc:

void openWindow(int width, int height, IStr title, bool vsync, int fpsMax, int windowMinWidth, int windowMinHeight) {
    _backendState = cast(BackendState*) jokaMalloc(BackendState.sizeof);
    if (_backendState == null) return;
    *_backendState = BackendState.init;
    _backendState.textures.push(WebTexture());
    _backendState.fonts.push(WebFont());
    _backendState.sounds.push(WebSound());
    _backendState.viewports.push(WebViewport());

    _backendState.vsync = vsync;
    _backendState.fpsMax = fpsMax;
    _webOpenWindow(width, height, title.ptr, title.length);
    _backendState.vertices = cast(WebVertex*) jokaMalloc(WebVertex.sizeof * 4 * defaultBackendMaxQuadCount);
    _backendState.startTime = _webTime();
    randomize();

    Rgba[1] pixel = Rgba(255, 255, 255, 255);
    _backendState.whiteTexture = _webCreateTexture();
    _webTextureImage(_backendState.whiteTexture, 1, 1, pixel.ptr, 1);
    _bindTarget(0, _webWindowWidth(), _webWindowHeight());
}

void closeWindow() {
    freeAllTextures(false);
    freeAllFonts(false, false);
    freeAllSounds(false);
    freeAllViewports(false);
    _flush();
    _backendState.fileBuffer.free();
    _backendState.pixelBuffer.free();
    _backendState.surfacePixels.free();
    pngFreeBuffers();
    ttfFreeBuffers();
    jokaFree(_backendState.vertices);
    jokaFree(_backendState);
    _backendState = null;
}

// ---------- Batching
void _flush() {
    // All new surface parts are uploaded at once, before the draws that use them.
    auto start = _backendState.surfaceDirtyStart;
    auto end = _backendState.surfaceDirtyEnd;
    if (end.x) {
        auto pixels = _backendState.surfacePixels.items.ptr + cast(Sz) start.y * defaultBackendSurfaceAtlasSide + start.x;
        _webTextureRegion(_backendState.surfaceAtlas.handle, start.x, start.y, end.x - start.x, end.y - start.y, pixels, defaultBackendSurfaceAtlasSide);
        _backendState.surfaceDirtyEnd = IVec2();
    }
    if (_backendState.vertexCount == 0) return;
    _webDraw(_backendState.vertices, _backendState.vertexCount, _backendState.batchTexture);
    _backendState.vertexCount = 0;
}

// The corners are in the order: top left, bottom left, bottom right, top right.
void _pushQuad(int texture, const ref Vec2[4] points, const ref Vec2[4] uvs, Rgba color) {
    if (texture != _backendState.batchTexture || _backendState.vertexCount == 4 * defaultBackendMaxQuadCount) {
        _flush();
        _backendState.batchTexture = texture;
    }
    foreach (i; 0 .. 4) {
        auto point = _backendState.matrix.apply(points[i]);
        _backendState.vertices[_backendState.vertexCount++] = WebVertex(point.x, point.y, uvs[i].x, uvs[i].y, color);
    }
}

void _pushShape(Vec2 a, Vec2 b, Vec2 c, Vec2 d, Rgba color) {
    Vec2[4] points = [a, b, c, d];
    Vec2[4] uvs = [Vec2(), Vec2(), Vec2(), Vec2()];
    _pushQuad(_backendState.whiteTexture, points, uvs, color);
}

// Returns the corners of a rectangle that is rotated around its origin.
Vec2[4] _corners(Rect target, Vec2 origin, float rotation) {
    auto s = rotation == 0.0f ? 0.0f : sin(rotation * _webRadians);
    auto c = rotation == 0.0f ? 1.0f : cos(rotation * _webRadians);
    Vec2 corner(float x, float y) {
        auto dx = x - origin.x;
        auto dy = y - origin.y;
        return Vec2(target.position.x + dx * c - dy * s, target.position.y + dx * s + dy * c);
    }
    return [corner(0, 0), corner(0, target.size.y), corner(target.size.x, target.size.y), corner(target.size.x, 0)];
}

// NOTE: Negative sizes flip the area, the same way raylib does it.
void _pushTexture(ref WebTexture texture, Rect area, Rect target, Vec2 origin, float rotation, Rgba color) {
    if (!texture.handle || texture.width <= 0 || texture.height <= 0) return;
    auto isFlippedX = area.size.x < 0.0f;
    if (isFlippedX) area.size.x = -area.size.x;
    if (area.size.y < 0.0f) area.position.y -= area.size.y;
    if (target.size.x < 0.0f) target.size.x = -target.size.x;
    if (target.size.y < 0.0f) target.size.y = -target.size.y;

    auto left = area.position.x / texture.width;
    auto right = (area.position.x + area.size.x) / texture.width;
    auto top = area.position.y / texture.height;
    auto bottom = (area.position.y + area.size.y) / texture.height;
    if (isFlippedX) {
        auto temp = left;
        left = right;
        right = temp;
    }
    auto points = _corners(target, origin, rotation);
    Vec2[4] uvs = [Vec2(left, top), Vec2(left, bottom), Vec2(right, bottom), Vec2(right, top)];
    _pushQuad(texture.handle, points, uvs, color);
}

void _bindTarget(int framebuffer, int width, int height) {
    _flush();
    _backendState.matrix = WebMatrix();
    _backendState.targetFramebuffer = framebuffer;
    _backendState.targetWidth = width;
    _backendState.targetHeight = height;
    _webBindFramebuffer(framebuffer, width, height);
}

// ---------- Textures
WebTexture _makeTexture(int width, int height, const(Rgba)* pixels, Filter filter = Filter.init, Wrap wrap = Wrap.init) {
    auto result = WebTexture(_webCreateTexture(), width, height, filter, wrap);
    _uploadTexture(result, width, height, pixels, width);
    _applyTextureSettings(result);
    return result;
}

void _uploadTexture(ref WebTexture texture, int width, int height, const(Rgba)* pixels, int rowLength) {
    // NOTE: Draws that are waiting would also get the new pixels.
    _flush();
    texture.width = width;
    texture.height = height;
    _webTextureImage(texture.handle, width, height, pixels, rowLength);
    if (texture.hasMipmaps) _webGenerateMipmaps(texture.handle);
}

void _applyTextureSettings(ref WebTexture texture) {
    _flush();
    _webTextureSettings(texture.handle, texture.filter, texture.wrap, texture.hasMipmaps);
}

void _setTextureFilter(ref WebTexture texture, Filter value) {
    if (value == Filter.trilinear && !texture.hasMipmaps) {
        _flush();
        _webGenerateMipmaps(texture.handle);
        texture.hasMipmaps = true;
    }
    texture.filter = value;
    _applyTextureSettings(texture);
}

void _freeTexture(ref WebTexture texture) {
    if (!texture.handle) return;
    _flush();
    _webFreeTexture(texture.handle);
    texture = WebTexture();
}

Maybe!ResourceId _appendTexture(WebTexture texture) {
    auto id = _backendState.textures.append(texture);
    if (id == GenIndex.invalidIndex) {
        _freeTexture(texture);
        return Maybe!ResourceId(Fault.overflow);
    }
    return Maybe!ResourceId(id);
}

const(ubyte)[] _readFile(IStr path, ref Fault fault) {
    fault = readBytesIntoBuffer(path, _backendState.fileBuffer);
    return fault == Fault.none ? cast(const(ubyte)[]) _backendState.fileBuffer.items : null;
}

// Decodes into the scratch buffer.
Fault _decodePng(const(ubyte)[] memory, out int width, out int height) {
    if (!pngSize(memory, width, height)) return Fault.invalid;
    _backendState.pixelBuffer.resizeBlank(cast(Sz) width * height);
    return pngDecode(memory, _backendState.pixelBuffer.items) ? Fault.none : Fault.invalid;
}

Maybe!Surface loadSurface(IStr path, IStr file = __FILE__, Sz line = __LINE__) {
    auto fault = Fault.none;
    auto memory = _readFile(path, fault);
    if (fault != Fault.none) return Maybe!Surface(fault);
    return loadSurface(memory, ".png", file, line);
}

Maybe!Surface loadSurface(const(ubyte)[] memory, IStr ext = ".png", IStr file = __FILE__, Sz line = __LINE__) {
    int width, height;
    if (!pngSize(memory, width, height)) return Maybe!Surface(Fault.invalid);
    auto result = Surface(width, height, file, line);
    if (!pngDecode(memory, result.pixels)) {
        result.free();
        return Maybe!Surface(Fault.invalid);
    }
    return Maybe!Surface(result);
}

Maybe!ResourceId loadTexture(IStr path) {
    auto fault = Fault.none;
    auto memory = _readFile(path, fault);
    if (fault != Fault.none) return Maybe!ResourceId(fault);
    return loadTexture(memory);
}

Maybe!ResourceId loadTexture(const(ubyte)[] memory, IStr ext = ".png") {
    int width, height;
    auto fault = _decodePng(memory, width, height);
    if (fault != Fault.none) return Maybe!ResourceId(fault);
    return _appendTexture(_makeTexture(width, height, _backendState.pixelBuffer.items.ptr));
}

bool _hasAllPixels(ref Surface surface) {
    return surface.width > 0 && surface.height > 0 && surface.pixels.length >= cast(Sz) surface.width * surface.height;
}

Maybe!ResourceId loadTexture(ref Surface surface) {
    if (!_hasAllPixels(surface)) return Maybe!ResourceId(Fault.invalid);
    return _appendTexture(_makeTexture(surface.width, surface.height, surface.pixels.ptr, surface.filter, surface.wrap));
}

void updateTexture(ResourceId id, ref Surface surface) {
    if (!textureIsValid(id) || !_hasAllPixels(surface)) return;
    _uploadTexture(_backendState.textures[id], surface.width, surface.height, surface.pixels.ptr, surface.width);
}

// ---------- Fonts
Maybe!ResourceId _appendFont(WebFont font) {
    auto id = _backendState.fonts.append(font);
    if (id == GenIndex.invalidIndex) {
        _freeTexture(font.texture);
        jokaFree(font.glyphs.ptr);
        return Maybe!ResourceId(Fault.overflow);
    }
    return Maybe!ResourceId(id);
}

Maybe!ResourceId loadFont(IStr path, int size, int runeSpacing, int lineSpacing, IStr32 runes) {
    auto fault = Fault.none;
    auto memory = _readFile(path, fault);
    if (fault != Fault.none) return Maybe!ResourceId(fault);
    return loadFont(memory, size, runeSpacing, lineSpacing, runes);
}

Maybe!ResourceId loadFont(const(ubyte)[] memory, int size, int runeSpacing, int lineSpacing, IStr32 runes, IStr ext = ".ttf") {
    enum defaultRuneCount = 95;
    enum atlasWidth = 1024;

    auto ttf = TtfFont();
    if (size <= 0 || !ttfInit(ttf, memory)) return Maybe!ResourceId(Fault.invalid);
    auto scale = ttfScale(ttf, size);
    auto ascent = cast(int) (ttfAscent(ttf) * scale);
    auto glyphs = jokaMakeSlice!GlyphInfo(runes.length ? runes.length : defaultRuneCount);

    // The first pass finds a place for every glyph and the second one draws them.
    auto cursor = IVec2(1, 1);
    auto rowHeight = 0;
    foreach (i, ref glyph; glyphs) {
        glyph.value = runes.length ? cast(int) runes[i] : cast(int) i + 32;
        auto index = ttfGlyphIndex(ttf, glyph.value);
        auto box = ttfBitmapBox(ttf, index, scale);
        glyph.advanceX = cast(int) (ttfAdvance(ttf, index) * scale);
        glyph.offset = IVec2(box.position.x, box.position.y + ascent);
        if (glyph.value == ' ') box.size = IVec2(glyph.advanceX, size);
        if (cursor.x + box.size.x + 1 > atlasWidth) {
            cursor = IVec2(1, cursor.y + rowHeight + 1);
            rowHeight = 0;
        }
        glyph.rect = IRect(cursor.x, cursor.y, min(box.size.x, atlasWidth - 2), box.size.y);
        cursor.x += box.size.x + 1;
        rowHeight = max(rowHeight, box.size.y);
    }

    auto height = cursor.y + rowHeight + 1;
    _backendState.pixelBuffer.resizeBlank(cast(Sz) atlasWidth * height);
    auto pixels = _backendState.pixelBuffer.items;
    pixels[] = Rgba(255, 255, 255, 0);
    foreach (ref glyph; glyphs) {
        if (glyph.value == ' ') continue;
        auto index = ttfGlyphIndex(ttf, glyph.value);
        auto box = ttfBitmapBox(ttf, index, scale);
        box.size.x = glyph.rect.size.x;
        ttfDrawGlyph(ttf, index, scale, box, pixels.ptr + cast(Sz) glyph.rect.position.y * atlasWidth + glyph.rect.position.x, atlasWidth);
    }

    return _appendFont(WebFont(
        _makeTexture(atlasWidth, height, pixels.ptr),
        glyphs,
        size,
        runeSpacing >= 0 ? runeSpacing : 0,
        lineSpacing >= 0 ? lineSpacing : size,
    ));
}

Maybe!ResourceId loadFont(ResourceId texture, int tileWidth, int tileHeight) {
    if (texture.value == 0 || tileWidth <= 0 || tileHeight <= 0) return Maybe!ResourceId(Fault.invalid);
    auto resource = _backendState.textures[texture];
    auto colCount = resource.width / tileWidth;
    auto maxCount = (resource.height / tileHeight) * colCount;
    if (maxCount <= 0) return Maybe!ResourceId(Fault.invalid);

    auto glyphs = jokaMakeSlice!GlyphInfo(maxCount);
    foreach (i, ref glyph; glyphs) {
        glyph = GlyphInfo();
        glyph.value = cast(int) i + 32;
        glyph.rect = IRect((cast(int) i % colCount) * tileWidth, (cast(int) i / colCount) * tileHeight, tileWidth, tileHeight);
    }
    auto id = _backendState.fonts.append(WebFont(resource, glyphs, tileHeight, 0, tileHeight));
    if (id == GenIndex.invalidIndex) {
        jokaFree(glyphs.ptr);
        return Maybe!ResourceId(Fault.overflow);
    }
    _backendState.textures.remove(texture); // Remove ID, but not the resource.
    return Maybe!ResourceId(id);
}

// ---------- Viewports
void _loadViewportData(ref WebViewport viewport, int width, int height) {
    if (width <= 0 || height <= 0) return;
    viewport.texture = _makeTexture(width, height, null, viewport.texture.filter, viewport.texture.wrap);
    viewport.framebuffer = _webCreateFramebuffer(viewport.texture.handle);
}

void _freeViewportData(ref WebViewport viewport) {
    if (viewport.framebuffer) _webFreeFramebuffer(viewport.framebuffer);
    viewport.framebuffer = 0;
    auto filter = viewport.texture.filter;
    auto wrap = viewport.texture.wrap;
    _freeTexture(viewport.texture);
    viewport.texture.filter = filter;
    viewport.texture.wrap = wrap;
}

Maybe!ResourceId loadViewport(int width, int height, Rgba color, Blend blend) {
    auto resource = WebViewport();
    _loadViewportData(resource, width, height);
    resource.color = color;
    resource.blend = blend;
    auto id = _backendState.viewports.append(resource);
    if (id == GenIndex.invalidIndex) {
        _freeViewportData(resource);
        return Maybe!ResourceId(Fault.overflow);
    }
    return Maybe!ResourceId(id);
}

// ---------- Sounds
bool _hasSoundExtension(IStr path, IStr ext) {
    if (path.length < ext.length) return false;
    foreach (i, c; path[$ - ext.length .. $]) {
        if (toUpper(c) != toUpper(ext[i])) return false;
    }
    return true;
}

Maybe!ResourceId loadSound(IStr path, float volume = 1.0f, float pitch = 1.0f, bool canRepeat = false, float pitchVariance = 1.0f, bool isFullyLoaded = false) {
    version (ParinNoAudio) {
        return Maybe!ResourceId(Fault.invalid);
    } else {
        auto resource = WebSound();
        resource.buffer = _webLoadSound(path.ptr, path.length);
        if (!resource.buffer) return Maybe!ResourceId(Fault.invalid);
        resource.duration = _webSoundDuration(resource.buffer);
        // NOTE: Acts like a stream in the raylib backend, so both backends agree on what can seek and overlap.
        resource.canSeek = !isFullyLoaded && !_hasSoundExtension(path, ".wav") && resource.duration >= defaultBackendMinStreamDuration;

        auto id = _backendState.sounds.append(resource);
        if (id == GenIndex.invalidIndex) return Maybe!ResourceId(Fault.overflow);
        soundSetVolume(id, volume);
        soundSetPitch(id, pitch, true);
        soundSetCanRepeat(id, canRepeat);
        soundSetPitchVariance(id, pitchVariance);
        return Maybe!ResourceId(id);
    }
}

void freeAllTextures(bool canSkipFirst) {
    foreach (id; _backendState.textures.ids) if (id.value) {
        if (canSkipFirst && id.value == 1) {} else textureFree(id);
    }
}

void freeAllFonts(bool canSkipFirst, bool canSkipSecond /* LOL */) {
    foreach (id; _backendState.fonts.ids) if (id.value) {
        if ((canSkipFirst && id.value == 1) || (canSkipSecond && id.value == 2)) {} else fontFree(id);
    }
}

void freeAllSounds(bool canSkipFirst) {
    foreach (id; _backendState.sounds.ids) if (id.value) {
        if (canSkipFirst && id.value == 1) {} else soundFree(id);
    }
}

void freeAllViewports(bool canSkipFirst) {
    foreach (id; _backendState.viewports.ids) if (id.value) {
        if (canSkipFirst && id.value == 1) {} else viewportFree(id);
    }
}

Sz textureCount() {
    return _backendState.textures.length - 1;
}

Sz fontCount() {
    return _backendState.fonts.length - 1;
}

Sz soundCount() {
    return _backendState.sounds.length - 1;
}

Sz viewportCount() {
    return _backendState.viewports.length - 1;
}

pragma(inline, true)
bool textureIsValid(ResourceId id) {
    return id.value != 0 && _backendState.textures.has(id);
}

Filter textureFilter(ResourceId id) {
    return id.value ? _backendState.textures[id].filter : Filter.init;
}

void textureSetFilter(ResourceId id, Filter value) {
    if (id.value) _setTextureFilter(_backendState.textures[id], value);
}

Wrap textureWrap(ResourceId id) {
    return id.value ? _backendState.textures[id].wrap : Wrap.init;
}

void textureSetWrap(ResourceId id, Wrap value) {
    if (id.value == 0) return;
    auto resource = &_backendState.textures[id];
    resource.wrap = value;
    _applyTextureSettings(*resource);
}

int textureWidth(ResourceId id) {
    return id.value ? _backendState.textures[id].width : 0;
}

int textureHeight(ResourceId id) {
    return id.value ? _backendState.textures[id].height : 0;
}

Vec2 textureSize(ResourceId id) {
    return Vec2(textureWidth(id), textureHeight(id));
}

void textureFree(ResourceId id) {
    if (id.value == 0) return;
    _freeTexture(_backendState.textures[id]);
    _backendState.textures.remove(id);
}

pragma(inline, true)
bool fontIsValid(ResourceId id) {
    return id.value != 0 && _backendState.fonts.has(id);
}

Filter fontFilter(ResourceId id) {
    return id.value ? _backendState.fonts[id].texture.filter : Filter.init;
}

void fontSetFilter(ResourceId id, Filter value) {
    if (id.value) _setTextureFilter(_backendState.fonts[id].texture, value);
}

Wrap fontWrap(ResourceId id) {
    return id.value ? _backendState.fonts[id].texture.wrap : Wrap.init;
}

void fontSetWrap(ResourceId id, Wrap value) {
    if (id.value == 0) return;
    auto resource = &_backendState.fonts[id];
    resource.texture.wrap = value;
    _applyTextureSettings(resource.texture);
}

int fontSize(ResourceId id) {
    return id.value ? _backendState.fonts[id].size : 0;
}

int fontRuneSpacing(ResourceId id) {
    return id.value ? _backendState.fonts[id].runeSpacing : 0;
}

void fontSetRuneSpacing(ResourceId id, int value) {
    if (id.value) _backendState.fonts[id].runeSpacing = value;
}

int fontLineSpacing(ResourceId id) {
    return id.value ? _backendState.fonts[id].lineSpacing : 0;
}

void fontSetLineSpacing(ResourceId id, int value) {
    if (id.value) _backendState.fonts[id].lineSpacing = value;
}

GlyphInfo _findGlyph(ref WebFont font, int rune) {
    auto index = rune - 32;
    if (index >= 0 && index < font.glyphs.length && font.glyphs[index].value == rune) return font.glyphs[index];
    auto fallback = GlyphInfo();
    foreach (i, ref glyph; font.glyphs) {
        if (glyph.value == rune) return glyph;
        if (i == 0 || glyph.value == '?') fallback = glyph;
    }
    return fallback;
}

GlyphInfo fontGlyphInfo(ResourceId id, int rune) {
    return id.value ? _findGlyph(_backendState.fonts[id], rune) : GlyphInfo();
}

void fontFree(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.fonts[id];
    _freeTexture(resource.texture);
    jokaFree(resource.glyphs.ptr);
    _backendState.fonts.remove(id);
}

pragma(inline, true)
bool soundIsValid(ResourceId id) {
    return id.value != 0 && _backendState.sounds.has(id);
}

float soundVolume(ResourceId id) {
    return id.value ? _backendState.sounds[id].volume : 0.0f;
}

// Sends the settings of a sound to everything that is playing it.
void _refreshSound(ResourceId id) {
    auto resource = &_backendState.sounds[id];
    if (resource.voice) _webUpdateVoice(resource.voice, resource.volume, resource.pan, resource.pitch);
    foreach (ref voice; _backendState.voices) {
        if (voice.owner == id) _webUpdateVoice(voice.voice, resource.volume, resource.pan, 0.0f);
    }
}

void _applySoundVolume(ResourceId id, float value) {
    _backendState.sounds[id].volume = value;
    _refreshSound(id);
}

void soundSetVolume(ResourceId id, float value) {
    if (id.value == 0) return;
    _backendState.sounds[id].fadeDuration = 0.0f;
    _applySoundVolume(id, value);
}

float soundPan(ResourceId id) {
    return id.value ? _backendState.sounds[id].pan : 0.0f;
}

void soundSetPan(ResourceId id, float value) {
    if (id.value == 0) return;
    _backendState.sounds[id].pan = min(max(value, 0.0f), 1.0f);
    _refreshSound(id);
}

float soundPitch(ResourceId id) {
    return id.value ? _backendState.sounds[id].pitch : 0.0f;
}

void soundSetPitch(ResourceId id, float value, bool canUpdatePitchVarianceBase) {
    if (id.value == 0 || !(value > 0.0f)) return;
    auto resource = &_backendState.sounds[id];
    resource.pitch = value;
    if (canUpdatePitchVarianceBase) resource.pitchVarianceBase = value;
    if (resource.voice) _webUpdateVoice(resource.voice, resource.volume, resource.pan, value);
}

float soundPitchVariance(ResourceId id) {
    return id.value ? _backendState.sounds[id].pitchVariance : 0.0f;
}

void soundSetPitchVariance(ResourceId id, float value) {
    if (id.value == 0) return;
    auto resource = &_backendState.sounds[id];
    auto wasVaried = resource.pitchVariance != 1.0f;
    resource.pitchVariance = value;
    if (wasVaried && value == 1.0f) soundSetPitch(id, resource.pitchVarianceBase, false);
}

float soundPitchVarianceBase(ResourceId id) {
    return id.value ? _backendState.sounds[id].pitchVarianceBase : 0.0f;
}

void soundSetPitchVarianceBase(ResourceId id, float value) {
    if (id.value) _backendState.sounds[id].pitchVarianceBase = value;
}

bool soundCanRepeat(ResourceId id) {
    return id.value ? _backendState.sounds[id].canRepeat : false;
}

// NOTE: The browser repeats streams, so there is no gap. Other sounds are played again like in raylib.
void _applySoundLoop(ref WebSound resource) {
    if (resource.voice) _webSetVoiceLoop(resource.voice, resource.canRepeat && resource.canSeek);
}

void soundSetCanRepeat(ResourceId id, bool value) {
    if (id.value == 0) return;
    _backendState.sounds[id].canRepeat = value;
    _applySoundLoop(_backendState.sounds[id]);
}

bool soundIsActive(ResourceId id) {
    return id.value ? _backendState.sounds[id].isActive : false;
}

bool soundIsPaused(ResourceId id) {
    return id.value ? _backendState.sounds[id].isPaused : false;
}

float soundTime(ResourceId id) {
    if (id.value == 0) return 0.0f;
    auto resource = &_backendState.sounds[id];
    return resource.voice ? _webVoiceTime(resource.voice) : resource.time;
}

float soundDuration(ResourceId id) {
    return id.value ? _backendState.sounds[id].duration : 0.0f;
}

float soundProgress(ResourceId id) {
    auto duration = soundDuration(id);
    if (!(duration > 0.0f)) return 0.0f;
    return min(max(soundTime(id) / duration, 0.0f), 1.0f);
}

void soundFree(ResourceId id) {
    if (id.value == 0) return;
    stopSound(id);
    foreach (ref voice; _backendState.voices) {
        if (voice.owner == id) voice = WebVoice();
    }
    _backendState.sounds.remove(id);
}

pragma(inline, true)
bool viewportIsValid(ResourceId id) {
    return id.value != 0 && _backendState.viewports.has(id);
}

Filter viewportFilter(ResourceId id) {
    return id.value ? _backendState.viewports[id].texture.filter : Filter.init;
}

void viewportSetFilter(ResourceId id, Filter value) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    if (!resource.texture.handle) return;
    resource.texture.filter = value;
    _applyTextureSettings(resource.texture);
}

Wrap viewportWrap(ResourceId id) {
    return id.value ? _backendState.viewports[id].texture.wrap : Wrap.init;
}

void viewportSetWrap(ResourceId id, Wrap value) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    if (!resource.texture.handle) return;
    resource.texture.wrap = value;
    _applyTextureSettings(resource.texture);
}

Blend viewportBlend(ResourceId id) {
    return id.value ? _backendState.viewports[id].blend : Blend();
}

void viewportSetBlend(ResourceId id, Blend value) {
    if (id.value) _backendState.viewports[id].blend = value;
}

Rgba viewportColor(ResourceId id) {
    return id.value ? _backendState.viewports[id].color : Rgba();
}

void viewportSetColor(ResourceId id, Rgba value) {
    if (id.value) _backendState.viewports[id].color = value;
}

int viewportWidth(ResourceId id) {
    return id.value ? _backendState.viewports[id].texture.width : 0;
}

int viewportHeight(ResourceId id) {
    return id.value ? _backendState.viewports[id].texture.height : 0;
}

Vec2 viewportSize(ResourceId id) {
    return Vec2(viewportWidth(id), viewportHeight(id));
}

bool viewportIsFirstUse(ResourceId id) {
    return id.value ? _backendState.viewports[id].isFirstUse : false;
}

bool viewportIsAttached(ResourceId id) {
    return id.value ? _backendState.viewports[id].isAttached : false;
}

void viewportResize(ResourceId id, int newWidth, int newHeight) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    if (resource.texture.width == newWidth && resource.texture.height == newHeight) return;
    _freeViewportData(*resource);
    if (newWidth <= 0 || newHeight <= 0) return;
    _loadViewportData(*resource, newWidth, newHeight);
    resource.isFirstUse = true;
}

void viewportFree(ResourceId id) {
    if (id.value == 0) return;
    _freeViewportData(_backendState.viewports[id]);
    _backendState.viewports.remove(id);
}

// ---------- Window
void beginDroppedPaths() {
    auto count = _webDroppedCount();
    if (!count) return;
    _backendState.droppedPaths.clear();
    Sz used = 0;
    foreach (i; 0 .. min(count, defaultBackendMaxDroppedPathCount)) {
        auto buffer = _backendState.droppedPathsData[][used .. $];
        auto length = _webDroppedPath(i, buffer.ptr, buffer.length);
        if (!length) break;
        _backendState.droppedPaths.append(buffer[0 .. length]);
        used += length;
    }
}

void endDroppedPaths() {
    if (!_backendState.droppedPaths.length) return;
    _backendState.droppedPaths.clear();
    _webClearDropped();
}

IStr[] droppedPaths() {
    return _backendState.droppedPaths.items;
}

int screenWidth() {
    return _webScreenWidth();
}

int screenHeight() {
    return _webScreenHeight();
}

int windowWidth() {
    return _webWindowWidth();
}

int windowHeight() {
    return _webWindowHeight();
}

// NOTE: Fullscreen is ignored on the web, like in the raylib backend.
bool isFullscreen() {
    return false;
}

void setIsFullscreen(bool value) {}

void _updateIsFullscreen() {}

bool isWindowCloseButtonPressed() {
    return false;
}

bool isWindowResized() {
    return _backendState.isResized;
}

void setWindowMinSize(int width, int height) {}

void setWindowMaxSize(int width, int height) {}

void setWindowTitle(IStr value) {
    _webSetTitle(value.ptr, value.length);
}

Fault setWindowIconFromFiles(IStr path) {
    return Fault.none;
}

// NOTE: Screenshots are not saved to files on the web, like in the raylib backend.
Fault takeScreenshot(IStr path, ResourceId canvasViewportId, bool hasAlpha) {
    return path.endsWith(".png") ? Fault.none : Fault.invalid;
}

Maybe!ResourceId takeScreenshotAndUseAsTexture(ResourceId canvasViewportId, bool hasAlpha) {
    auto framebuffer = 0;
    auto width = windowWidth;
    auto height = windowHeight;
    if (canvasViewportId.value) {
        auto resource = &_backendState.viewports[canvasViewportId];
        if (!resource.framebuffer) return Maybe!ResourceId(Fault.invalid);
        framebuffer = resource.framebuffer;
        width = resource.texture.width;
        height = resource.texture.height;
    }
    auto previousFramebuffer = _backendState.targetFramebuffer;
    auto previousSize = IVec2(_backendState.targetWidth, _backendState.targetHeight);
    auto previousMatrix = _backendState.matrix;
    _bindTarget(framebuffer, width, height);
    _backendState.pixelBuffer.resizeBlank(cast(Sz) width * height);
    auto pixels = _backendState.pixelBuffer.items;
    _webReadPixels(width, height, pixels.ptr);
    _bindTarget(previousFramebuffer, previousSize.x, previousSize.y);
    _backendState.matrix = previousMatrix;

    // The first row that was read is the bottom one.
    foreach (y; 0 .. height / 2) {
        foreach (x; 0 .. width) {
            auto a = cast(Sz) y * width + x;
            auto b = cast(Sz) (height - 1 - y) * width + x;
            auto temp = pixels[a];
            pixels[a] = pixels[b];
            pixels[b] = temp;
        }
    }
    if (!hasAlpha) foreach (ref pixel; pixels) pixel.a = 255;
    return _appendTexture(_makeTexture(width, height, pixels.ptr));
}

void openUrl(IStr url) {
    _webOpenUrl(url.ptr, url.length);
}

// ---------- Time And Random
int fps() {
    return cast(int) (_backendState.fps + 0.5f);
}

int fpsMax() {
    return _backendState.fpsMax;
}

void setFpsMax(int value) {
    _backendState.fpsMax = value > 0 ? value : 0;
    _backendState.frameDebt = 0.0f;
}

double elapsedTime() {
    return _webTime() - _backendState.startTime;
}

float deltaTime() {
    return _backendState.frameTime;
}

void setRandomSeed(int value) {
    // NOTE: A state of zero would only give zeros.
    _backendState.randomState = ((cast(ulong) value + 1) * 0x9E3779B97F4A7C15UL) | 1;
}

void randomize() {
    setRandomSeed(cast(int) cast(long) (_webTime() * 1_000_000.0));
}

int randi() {
    auto x = _backendState.randomState;
    x ^= x << 13;
    x ^= x >> 7;
    x ^= x << 17;
    _backendState.randomState = x;
    return cast(int) (x >> 33);
}

float randf() {
    return randi / cast(float) int.max;
}

WebMatrix _cameraMatrix(ref Camera camera, Vec2 canvasSize, Rounding type) {
    auto offset = Rect(canvasSize).origin(camera.isCentered ? Hook.center : Hook.topLeft).applyRounding(type);
    auto target = camera.sum.applyRounding(type);
    auto result = WebMatrix();
    result.translate(offset.x, offset.y);
    result.rotate(camera.rotation);
    result.scale(camera.scale, camera.scale);
    result.translate(-target.x, -target.y);
    return result;
}

Vec2 toCanvasPoint(Vec2 point, ref Camera camera, Vec2 canvasSize) {
    return _cameraMatrix(camera, canvasSize, Rounding.none).apply(point);
}

Vec2 toScenePoint(Vec2 point, ref Camera camera, Vec2 canvasSize) {
    return _cameraMatrix(camera, canvasSize, Rounding.none).applyInverse(point);
}

ulong elapsedTicks() {
    return _backendState.elapsedTicks;
}

bool vsync() {
    return _backendState.vsync;
}

// NOTE: The browser always uses VSync.
void setVsync(bool value) {
    _backendState.vsync = value;
}

void _updateVsync() {}

bool isCursorVisible() {
    return _backendState.isCursorVisible;
}

void setIsCursorVisible(bool value) {
    _backendState.isCursorVisible = value;
    _webSetIsCursorVisible(value);
}

// ---------- Input
void _pressButton(ref ubyte state, bool isDownNow) {
    if (isDownNow) {
        if (!(state & _webDownFlag)) state |= _webDownFlag | _webPressedFlag;
    } else if (state & _webDownFlag) {
        state = cast(ubyte) ((state & ~_webDownFlag) | _webReleasedFlag);
    }
}

void pumpEvents() {
    _backendState.elapsedTicks += 1;
    foreach (ref key; _backendState.keys) key &= _webDownFlag;
    foreach (ref button; _backendState.buttons) button &= _webDownFlag;
    _backendState.keyQueue.clear();
    _backendState.runeQueue.clear();
    _backendState.previousMouse = _backendState.mouseBuffer;
    _backendState.wheel = 0.0f;
    _backendState.isResized = false;

    auto event = _WebEvent();
    while (_webPollEvent(&event)) {
        final switch (event.type) {
            case _WebEventType.none:
                break;
            case _WebEventType.keyDown:
            case _WebEventType.keyUp:
                if (event.code <= 0 || event.code > Keyboard.max) break;
                auto isDownNow = event.type == _WebEventType.keyDown;
                _pressButton(_backendState.keys[event.code], isDownNow);
                if (isDownNow) _backendState.keyQueue.append(cast(Keyboard) event.code);
                break;
            case _WebEventType.rune:
                _backendState.runeQueue.append(cast(dchar) event.code);
                break;
            case _WebEventType.mouseDown:
            case _WebEventType.mouseUp:
                _backendState.mouseBuffer = Vec2(event.x, event.y);
                if (event.code > 0 && event.code <= Mouse.max) _pressButton(_backendState.buttons[event.code], event.type == _WebEventType.mouseDown);
                break;
            case _WebEventType.mouseMove:
                _backendState.mouseBuffer = Vec2(event.x, event.y);
                break;
            case _WebEventType.wheel:
                _backendState.wheel += event.y;
                break;
            case _WebEventType.resize:
                _backendState.isResized = true;
                break;
        }
    }
    foreach (i; 0 .. _backendState.gamepads.length) {
        _backendState.previousGamepads[i] = _backendState.gamepads[i];
        _backendState.gamepads[i] = _webGamepad(cast(int) i);
    }
    foreach (id; _backendState.sounds.ids) _updateSound(id);
}

Keyboard _toKeyboard(char c) {
    c = cast(char) toUpper(c);
    if (c >= 'A' && c <= 'Z') return cast(Keyboard) (Keyboard.a + (c - 'A'));
    if (c >= '0' && c <= '9') return cast(Keyboard) (Keyboard.n0 + (c - '0'));
    switch (c) {
        case '\'': return Keyboard.apostrophe;
        case ',': return Keyboard.comma;
        case '-': return Keyboard.minus;
        case '.': return Keyboard.period;
        case '/': return Keyboard.slash;
        case ';': return Keyboard.semicolon;
        case '=': return Keyboard.equal;
        case '[': return Keyboard.bracketLeft;
        case ']': return Keyboard.bracketRight;
        case '\\': return Keyboard.backslash;
        case '`': return Keyboard.grave;
        case ' ': return Keyboard.space;
        default: return Keyboard.none;
    }
}

bool _hasKeyState(Keyboard key, ubyte flag) {
    return key != Keyboard.none && (_backendState.keys[key] & flag) != 0;
}

bool _hasButtonState(Mouse key, ubyte flag) {
    return (_backendState.buttons[key == Mouse.none ? Mouse.left : key] & flag) != 0;
}

bool _hasGamepadButton(uint mask, Gamepad key) {
    return key != Gamepad.none && (mask & (1u << key)) != 0;
}

uint _gamepadMask(ref StaticArray!(uint, 4) masks, int id) {
    return id >= 0 && id < masks.length ? masks[id] : 0;
}

bool isDown(char key) {
    return isDown(_toKeyboard(key));
}

bool isDown(Keyboard key) {
    return _hasKeyState(key, _webDownFlag);
}

bool isDown(Mouse key) {
    return _hasButtonState(key, _webDownFlag);
}

bool isDown(Gamepad key, int id = 0) {
    return _hasGamepadButton(_gamepadMask(_backendState.gamepads, id), key);
}

bool isPressed(char key) {
    return isPressed(_toKeyboard(key));
}

bool isPressed(Keyboard key) {
    return _hasKeyState(key, _webPressedFlag);
}

bool isPressed(Mouse key) {
    return _hasButtonState(key, _webPressedFlag);
}

bool isPressed(Gamepad key, int id = 0) {
    return _hasGamepadButton(_gamepadMask(_backendState.gamepads, id) & ~_gamepadMask(_backendState.previousGamepads, id), key);
}

bool isReleased(char key) {
    return isReleased(_toKeyboard(key));
}

bool isReleased(Keyboard key) {
    return _hasKeyState(key, _webReleasedFlag);
}

bool isReleased(Mouse key) {
    return _hasButtonState(key, _webReleasedFlag);
}

bool isReleased(Gamepad key, int id = 0) {
    return _hasGamepadButton(_gamepadMask(_backendState.previousGamepads, id) & ~_gamepadMask(_backendState.gamepads, id), key);
}

Vec2 mouse() {
    return _backendState.mouseBuffer;
}

Vec2 deltaMouse() {
    return _backendState.mouseBuffer - _backendState.previousMouse;
}

float deltaWheel() {
    return _backendState.wheel;
}

Keyboard dequeuePressedKey() {
    if (!_backendState.keyQueue.length) return Keyboard.none;
    auto result = _backendState.keyQueue[0];
    _backendState.keyQueue.popFront();
    return result;
}

dchar dequeuePressedRune() {
    if (!_backendState.runeQueue.length) return 0;
    auto result = _backendState.runeQueue[0];
    _backendState.runeQueue.popFront();
    return result;
}

// ---------- Sound Playback
float masterVolume() {
    return _backendState.masterVolume;
}

void setMasterVolume(float value) {
    _backendState.masterVolume = value;
    _webSetMasterVolume(value);
}

float _nextPitch(ref WebSound resource) {
    if (resource.pitchVariance == 1.0f) return resource.pitch;
    return resource.pitchVarianceBase + (resource.pitchVarianceBase * resource.pitchVariance - resource.pitchVarianceBase) * randf;
}

void _updateSoundPitchVariance(ResourceId id) {
    if (id.value) soundSetPitch(id, _nextPitch(_backendState.sounds[id]), false);
}

void _activateSound(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.sounds[id];
    resource.isActive = true;
    if (!resource.canSeek) resource.time = 0.0f;
    if (resource.voice) _webStopVoice(resource.voice);
    resource.voice = _webPlayVoice(resource.buffer, resource.time, resource.volume, resource.pan, resource.pitch);
    _applySoundLoop(*resource);
}

void _deactivateSound(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.sounds[id];
    resource.isActive = false;
    resource.time = 0.0f;
    if (resource.voice) _webStopVoice(resource.voice);
    resource.voice = 0;
}

bool _hasPlayingVoices(ResourceId id) {
    foreach (ref voice; _backendState.voices) {
        if (voice.owner == id && _webIsVoicePlaying(voice.voice)) return true;
    }
    return false;
}

WebVoice* _findVoice() {
    foreach (ref voice; _backendState.voices) {
        if (!voice.owner.value) return &voice;
        if (!_backendState.sounds[voice.owner].isPaused && !_webIsVoicePlaying(voice.voice)) return &voice;
    }
    auto result = &_backendState.voices[_backendState.voiceCursor];
    _backendState.voiceCursor = (_backendState.voiceCursor + 1) % defaultBackendMaxVoiceCount;
    return result;
}

void playSound(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.sounds[id];
    _cancelSoundFadeOut(id);
    if (resource.isActive) return;
    resumeSound(id);
    _updateSoundPitchVariance(id);
    _activateSound(id);
}

void playSoundOverlapped(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.sounds[id];
    // NOTE: Streams can't overlap.
    if (resource.canSeek) {
        playSound(id);
        return;
    }
    _cancelSoundFadeOut(id);
    resumeSound(id);
    auto voice = _findVoice();
    if (voice.voice) _webStopVoice(voice.voice);
    *voice = WebVoice(id, _webPlayVoice(resource.buffer, 0.0f, resource.volume, resource.pan, _nextPitch(*resource)));
}

void seekSound(ResourceId id, float seconds) {
    if (id.value == 0) return;
    auto resource = &_backendState.sounds[id];
    if (!resource.canSeek) return;
    resource.time = min(max(seconds, 0.0f), max(resource.duration - 0.01f, 0.0f));
    if (!resource.voice) return;
    _webStopVoice(resource.voice);
    resource.voice = _webPlayVoice(resource.buffer, resource.time, resource.volume, resource.pan, resource.pitch);
    _applySoundLoop(*resource);
    if (resource.isPaused) _webPauseVoice(resource.voice);
}

void _startSoundFade(ResourceId id, float target, float seconds, bool canStopAfterFade) {
    auto resource = &_backendState.sounds[id];
    resource.canStopAfterFade = canStopAfterFade;
    resource.fadeStart = resource.volume;
    resource.fadeTarget = target;
    resource.fadeTime = 0.0f;
    resource.fadeDuration = seconds;
}

void _cancelSoundFadeOut(ResourceId id) {
    auto resource = &_backendState.sounds[id];
    if (resource.fadeDuration <= 0.0f || !resource.canStopAfterFade) return;
    resource.fadeDuration = 0.0f;
    _applySoundVolume(id, resource.fadeTarget);
}

void fadeSoundVolume(ResourceId id, float target, float seconds) {
    if (id.value == 0) return;
    _cancelSoundFadeOut(id);
    if (seconds > 0.0f) _startSoundFade(id, target, seconds, false);
    else soundSetVolume(id, target);
}

void fadeSoundOut(ResourceId id, float seconds) {
    if (id.value == 0) return;
    auto resource = &_backendState.sounds[id];
    if (!resource.isActive && !_hasPlayingVoices(id)) return;
    // NOTE: The target is the volume that will be restored after stopping.
    auto target = resource.fadeDuration > 0.0f ? resource.fadeTarget : resource.volume;
    if (seconds > 0.0f) _startSoundFade(id, target, seconds, true);
    else stopSound(id);
}

void stopSound(ResourceId id) {
    if (id.value == 0) return;
    _cancelSoundFadeOut(id);
    resumeSound(id);
    _deactivateSound(id);
    foreach (ref voice; _backendState.voices) {
        if (voice.owner != id) continue;
        _webStopVoice(voice.voice);
        voice = WebVoice();
    }
}

void startSound(ResourceId id) {
    if (id.value == 0) return;
    stopSound(id);
    playSound(id);
}

void pauseSound(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.sounds[id];
    if (resource.isPaused) return;
    if (!resource.isActive && !_hasPlayingVoices(id)) return;
    resource.isPaused = true;
    if (resource.voice) _webPauseVoice(resource.voice);
    foreach (ref voice; _backendState.voices) {
        if (voice.owner == id) _webPauseVoice(voice.voice);
    }
}

void resumeSound(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.sounds[id];
    if (!resource.isPaused) return;
    resource.isPaused = false;
    if (resource.voice) _webResumeVoice(resource.voice);
    foreach (ref voice; _backendState.voices) {
        if (voice.owner == id) _webResumeVoice(voice.voice);
    }
}

// Returns true if the sound was stopped by the fade.
bool _updateSoundFade(ResourceId id) {
    auto resource = &_backendState.sounds[id];
    resource.fadeTime += deltaTime;
    auto isPlaying = resource.isActive || _hasPlayingVoices(id);
    if (isPlaying && resource.fadeTime < resource.fadeDuration) {
        auto end = resource.canStopAfterFade ? 0.0f : resource.fadeTarget;
        _applySoundVolume(id, resource.fadeStart + (end - resource.fadeStart) * (resource.fadeTime / resource.fadeDuration));
        return false;
    }
    if (resource.canStopAfterFade) {
        stopSound(id);
        return true;
    }
    resource.fadeDuration = 0.0f;
    _applySoundVolume(id, resource.fadeTarget);
    return false;
}

void _updateSound(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.sounds[id];
    if (resource.isPaused) return;
    if (resource.fadeDuration > 0.0f && _updateSoundFade(id)) return;
    if (!resource.isActive) return;
    if (_webIsVoicePlaying(resource.voice)) {
        if (!resource.canSeek) return;
        // A large jump back in time means that the sound has looped.
        auto time = _webVoiceTime(resource.voice);
        if (resource.time - time > resource.duration * 0.5f) _updateSoundPitchVariance(id);
        resource.time = time;
        return;
    }
    _deactivateSound(id);
    if (resource.canRepeat) playSound(id);
}

// ---------- Drawing
void beginDrawing() {
    _bindTarget(0, windowWidth, windowHeight);
    _webScissor(false, 0, 0, 0, 0);
    _webBlend(0);
    _backendState.surfaceCursor = IVec2();
    _backendState.surfaceRowHeight = 0;
}

void endDrawing() {
    _flush();
}

void beginCamera(ref Camera camera, Vec2 canvasSize, Rounding type) {
    camera.isAttached = true;
    _backendState.matrix = _cameraMatrix(camera, canvasSize, type);
}

void endCamera(ref Camera camera) {
    camera.isAttached = false;
    _backendState.matrix = WebMatrix();
}

void beginViewport(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    if (!resource.framebuffer) return;
    resource.isFirstUse = false;
    resource.isAttached = true;
    _bindTarget(resource.framebuffer, resource.texture.width, resource.texture.height);
}

void endViewport(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    if (!resource.framebuffer) return;
    resource.isAttached = false;
    _bindTarget(0, windowWidth, windowHeight);
}

// NOTE: The mode 0 is normal alpha blending. The other modes follow the order of `Blend`.
void beginBlend(Blend blend) {
    _flush();
    _webBlend(blend + 1);
}

void endBlend() {
    _flush();
    _webBlend(0);
}

void beginClip(Rect area) {
    _flush();
    auto x = cast(int) area.position.x;
    auto y = cast(int) area.position.y;
    auto width = max(cast(int) area.size.x, 0);
    auto height = max(cast(int) area.size.y, 0);
    _webScissor(true, x, _backendState.targetHeight - (y + height), width, height);
}

void endClip() {
    _flush();
    _webScissor(false, 0, 0, 0, 0);
}

void clearBackground(Rgba color) {
    _flush();
    _webClear(color.r, color.g, color.b, color.a);
}

void pushMatrix() {
    _backendState.matrixStack.append(_backendState.matrix);
}

void matrixTranslate(float x, float y, float z) {
    _backendState.matrix.translate(x, y);
}

// NOTE: Only rotations around the Z axis are supported.
void matrixRotate(float angle, float x, float y, float z) {
    _backendState.matrix.rotate(z < 0.0f ? -angle : angle);
}

void matrixScale(float x, float y, float z) {
    _backendState.matrix.scale(x, y);
}

void popMatrix() {
    if (!_backendState.matrixStack.length) return;
    _backendState.matrix = _backendState.matrixStack[_backendState.matrixStack.length - 1];
    _backendState.matrixStack.length -= 1;
}

void drawRect(Rect area, Rgba color, float thickness, Vec2 origin, float rotation) {
    if (thickness < 0) {
        auto points = _corners(area, origin, rotation);
        _pushShape(points[0], points[1], points[2], points[3], color);
        return;
    }
    auto x = area.position.x;
    auto y = area.position.y;
    auto w = area.size.x;
    auto h = area.size.y;
    if (thickness > w || thickness > h) thickness = min(w, h) * 0.5f;
    drawRect(Rect(x, y, w, thickness), color, -1.0f, Vec2(), 0.0f);
    drawRect(Rect(x, y + h - thickness, w, thickness), color, -1.0f, Vec2(), 0.0f);
    drawRect(Rect(x, y + thickness, thickness, h - thickness * 2.0f), color, -1.0f, Vec2(), 0.0f);
    drawRect(Rect(x + w - thickness, y + thickness, thickness, h - thickness * 2.0f), color, -1.0f, Vec2(), 0.0f);
}

void drawCirc(Circ area, Rgba color, float thickness) {
    auto segmentCount = thickness < 0 ? 36 : 30;
    auto inner = thickness < 0 ? 0.0f : max(area.radius - thickness, 0.0f);
    auto previous = Vec2(1.0f, 0.0f);
    foreach (i; 1 .. segmentCount + 1) {
        auto angle = i * (360.0f / segmentCount) * _webRadians;
        auto next = Vec2(cos(angle), sin(angle));
        _pushShape(
            area.position + previous * Vec2(inner),
            area.position + previous * Vec2(area.radius),
            area.position + next * Vec2(area.radius),
            area.position + next * Vec2(inner),
            color,
        );
        previous = next;
    }
}

void drawLine(Line area, Rgba color, float thickness) {
    auto dx = area.b.x - area.a.x;
    auto dy = area.b.y - area.a.y;
    auto length = sqrt(dx * dx + dy * dy);
    if (!(length > 0.0f) || !(thickness > 0.0f)) return;
    auto half = thickness / (2.0f * length);
    auto side = Vec2(-half * dy, half * dx);
    _pushShape(area.a - side, area.a + side, area.b + side, area.b - side, color);
}

// Copies a part of a surface into the atlas. Waiting draws don't use that space, so they can stay in the batch.
void _drawSurfaceWithAtlas(ref Surface surface, IRect part, Rect area, Rect target, Vec2 origin, float rotation, Rgba color) {
    // The part gets a border that repeats its edges, so smooth filtering doesn't read other parts.
    auto block = IVec2(part.size.x + 2, part.size.y + 2);
    auto cursor = &_backendState.surfaceCursor;
    if (cursor.x + block.x > defaultBackendSurfaceAtlasSide) {
        *cursor = IVec2(0, cursor.y + _backendState.surfaceRowHeight);
        _backendState.surfaceRowHeight = 0;
    }
    if (cursor.y + block.y > defaultBackendSurfaceAtlasSide) {
        _flush(); // The atlas is full, so the waiting draws have to go before it is used again.
        *cursor = IVec2();
        _backendState.surfaceRowHeight = 0;
    }

    auto atlas = &_backendState.surfaceAtlas;
    if (!atlas.handle) {
        *atlas = _makeTexture(defaultBackendSurfaceAtlasSide, defaultBackendSurfaceAtlasSide, null);
        _backendState.surfacePixels.resizeBlank(defaultBackendSurfaceAtlasSide * defaultBackendSurfaceAtlasSide);
    }
    if (atlas.filter != surface.filter) {
        atlas.filter = surface.filter;
        _applyTextureSettings(*atlas);
    }

    foreach (row; 0 .. block.y) {
        auto sourceY = part.position.y + min(max(row - 1, 0), part.size.y - 1);
        auto blockRow = _backendState.surfacePixels.items.ptr + cast(Sz) (cursor.y + row) * defaultBackendSurfaceAtlasSide + cursor.x;
        jokaMemcpy(blockRow + 1, surface.pixels.ptr + cast(Sz) sourceY * surface.width + part.position.x, part.size.x * Rgba.sizeof);
        blockRow[0] = blockRow[1];
        blockRow[block.x - 1] = blockRow[block.x - 2];
    }
    auto end = &_backendState.surfaceDirtyEnd;
    auto start = &_backendState.surfaceDirtyStart;
    if (!end.x) *start = *cursor;
    start.x = min(start.x, cursor.x); // A new row starts further left.
    *end = IVec2(max(end.x, cursor.x + block.x), max(end.y, cursor.y + block.y));

    area.position.x += cursor.x + 1 - part.position.x;
    area.position.y += cursor.y + 1 - part.position.y;
    _pushTexture(*atlas, area, target, origin, rotation, color);
    cursor.x += block.x;
    _backendState.surfaceRowHeight = max(_backendState.surfaceRowHeight, block.y);
}

void drawSurface(ref Surface surface, Rect area, Rect target, Vec2 origin, float rotation, Rgba color) {
    if (!_hasAllPixels(surface)) return;
    auto x = cast(int) floor(area.position.x);
    auto y = cast(int) floor(area.position.y);
    auto w = cast(int) ceil(area.position.x + (area.size.x < 0.0f ? -area.size.x : area.size.x)) - x;
    auto h = cast(int) ceil(area.position.y + (area.size.y < 0.0f ? -area.size.y : area.size.y)) - y;
    if (w <= 0 || h <= 0) return;
    auto isInside = x >= 0 && y >= 0 && x + w <= surface.width && y + h <= surface.height;
    auto fitsInAtlas = isInside && w + 2 <= defaultBackendSurfaceAtlasSide && h + 2 <= defaultBackendSurfaceAtlasSide;
    // Changing the atlas after it was drawn is slow, so it is only used when that pays off.
    auto texture = &_backendState.surfaceTexture;
    auto batch = _backendState.batchTexture;
    auto isAfterSurface = _backendState.vertexCount && (batch == texture.handle || batch == _backendState.surfaceAtlas.handle);
    _backendState.surfaceRunLength = isAfterSurface ? _backendState.surfaceRunLength + 1 : 0;
    if (fitsInAtlas && _backendState.surfaceRunLength >= defaultBackendSurfaceAtlasStart) {
        _drawSurfaceWithAtlas(surface, IRect(x, y, w, h), area, target, origin, rotation, color);
        return;
    }

    // Areas outside the surface need all of it, so that wrapping works.
    if (!texture.handle) texture.handle = _webCreateTexture();
    if (!isInside) {
        x = 0;
        y = 0;
        w = surface.width;
        h = surface.height;
    }
    _uploadTexture(*texture, w, h, surface.pixels.ptr + cast(Sz) y * surface.width + x, surface.width);
    texture.filter = surface.filter;
    texture.wrap = surface.wrap;
    _applyTextureSettings(*texture);
    area.position.x -= x;
    area.position.y -= y;
    _pushTexture(*texture, area, target, origin, rotation, color);
}

void drawTexture(ResourceId id, Rect area, Rect target, Vec2 origin, float rotation, Rgba color) {
    _pushTexture(_backendState.textures[id], area, target, origin, rotation, color);
}

void drawViewport(ResourceId id, Rect area, Rect target, Vec2 origin, float rotation, Rgba color) {
    _pushTexture(_backendState.viewports[id].texture, area, target, origin, rotation, color);
}

void drawRune(ResourceId id, int rune, Vec2 position, Rgba color) {
    auto resource = &_backendState.fonts[id];
    auto glyph = _findGlyph(*resource, rune);
    auto area = glyph.rect.toRect();
    auto target = Rect(position.x + glyph.offset.x, position.y + glyph.offset.y, area.size.x, area.size.y);
    _pushTexture(resource.texture, area, target, Vec2(), 0.0f, color);
}
