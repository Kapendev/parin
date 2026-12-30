// ---
// Copyright 2026 Alexandros F. G. Kapretsos
// SPDX-License-Identifier: MIT
// Email: alexandroskapretsos@gmail.com
// Project: https://github.com/Kapendev/parin
// ---

// NOTE: Only raylib 5.0 and 5.5 are supported. Stick to the 5.0 API.
//   Raylib 6.0 changed things like the sound pan range, so don't expect it to work.

module parin.backend.rl;

import rl = parin.bindings.rl;
version (Emscripten) {
    import em = parin.bindings.em;
}

import parin.joka.math;
import parin.joka.memory;
import parin.joka.types;
import parin.types;

__gshared BackendState* _backendState;

// ---------- Config
version (Emscripten) {
    enum defaultBackendResourcesCapacity = 256;
} else {
    enum defaultBackendResourcesCapacity = 2048;
}

enum defaultBackendMaxSurfaceCount = 4;
enum defaultBackendMaxSurfaceSide = 1024;
enum defaultBackendMaxLargeSurfaceCount = 8;
enum defaultBackendMaxVoiceCount = 32;
enum defaultBackendMinStreamDuration = 1.0f;
// ----------

alias BasicContainer(T)  = FixedList!(T, defaultBackendResourcesCapacity);
alias SparseContainer(T) = FixedList!(SparseListItem!T, defaultBackendResourcesCapacity);
alias GenData            = BasicContainer!(Gen);
alias TexturesData       = SparseList!(RlTexture, SparseContainer!(RlTexture));
alias FontsData          = SparseList!(RlFont, SparseContainer!(RlFont));
alias SoundsData         = SparseList!(RlSound, SparseContainer!(RlSound));
alias ViewportsData      = SparseList!(RlViewport, SparseContainer!(RlViewport));

alias RlFilter = int; /// Raylib texture filter modes.
alias RlWrap   = int; /// Raylib texture wrapping modes.
alias RlBlend  = int; /// Raylib texture blending modes.
alias RlKey    = int; /// Raylib input key.

/// A raylib texture.
struct RlTexture {
    rl.Texture2D data; /// Raylib data.
    Filter filter;     /// Texture filtering mode.
    Wrap wrap;         /// Texture wrapping mode.
}

/// A raylib font.
struct RlFont {
    rl.Font data;    /// Raylib data.
    int runeSpacing; /// The spacing between individual characters.
    int lineSpacing; /// The spacing between lines of text.
    Filter filter;   /// Texture filtering mode.
    Wrap wrap;       /// Texture wrapping mode.
}

/// A raylib sound.
struct RlSound {
    Union!(rl.Sound, rl.Music) data; /// Raylib data.
    float volume = 1.0f;             /// The volume. A value of 1.0 is max level.
    float pan = 0.5f;                /// The pan. A value of 0.0 is left, 0.5 is center and 1.0 is right.
    float pitch = 1.0f;              /// The pitch. A value of 1.0 is base level.
    float pitchVariance = 1.0f;      /// The pitch variance. A value of 1.0 is no variation.
    float pitchVarianceBase = 1.0f;  /// Used as a base when changing the pitch with `pitchVariance`.
    bool canRepeat;                  /// True if the sound can repeat when it ends.
    bool isActive;                   /// True is the sound is or has started playing.
    bool isPaused;                   /// True if the sound is paused.
    bool canSeek;                    /// True if the playback position can be changed.
    float time = 0.0f;               /// The playback time. Estimated for fully loaded sounds.
    bool canStopAfterFade;           /// True if the sound stops when the fade ends.
    float fadeStart = 0.0f;          /// The volume when the fade started.
    float fadeTarget = 0.0f;         /// The volume when the fade ends.
    float fadeTime = 0.0f;           /// The time passed since the fade started.
    float fadeDuration = 0.0f;       /// The length of the fade. A value of 0.0 means no fade.
}

/// A raylib sound alias used for overlapping sounds.
struct RlVoice {
    ResourceId owner; /// The sound of the alias. Null if the voice is empty.
    rl.Sound data;    /// Raylib data.
}

/// A raylib viewport.
struct RlViewport {
    rl.RenderTexture2D data; /// Raylib data.
    Rgba color;              /// The viewport background color.
    bool isAttached;         /// True if the viewport is currently in use.
    Filter filter;           /// Texture filtering mode.
    Wrap wrap;               /// Texture wrapping mode.
    Blend blend;             /// Texture blending mode.
    bool isFirstUse = true;  /// True if the viewport has never been used (attached).
}

struct BackendState {
    GenList!(TexturesData.Item.Item, TexturesData, GenData) textures;
    GenList!(FontsData.Item.Item, FontsData, GenData) fonts;
    GenList!(SoundsData.Item.Item, SoundsData, GenData) sounds;
    GenList!(ViewportsData.Item.Item, ViewportsData, GenData) viewports;
    BasicContainer!IStr droppedPaths;
    StaticArray!(RlVoice, defaultBackendMaxVoiceCount) voices;
    Sz voiceCursor;

    StaticArray!(RlTexture, defaultBackendMaxSurfaceCount) surfaceTextureBuffers;
    IVec2 surfaceCursor;
    int surfaceRowHeight;
    int surfaceCurrentSlot;
    StaticArray!(RlTexture, defaultBackendMaxLargeSurfaceCount) largeSurfaceTextures;
    StaticArray!(bool, defaultBackendMaxLargeSurfaceCount) largeSurfaceIsUsed;
    Rgba* surfaceCopyBuffer;
    Sz surfaceCopyCapacity;

    uint elapsedTicks;
    int fpsMax;
    Vec2 mouseBuffer;
    bool isCursorVisible;

    bool windowIsChanging;
    float windowChangeTime;
    int windowPreviousWindowWidth;
    int windowPreviousWindowHeight;

    bool vsyncIsChanging;
    bool vsync;
}

/// Updates the window every frame with the given function.
/// Returns when the given function returns true.
void updateWindow(alias updateWindowLoop)() {
    version (Emscripten) {
        static extern(C) void loopWebFunc() {
            if (updateWindowLoop) em.emscripten_cancel_main_loop();
        }

        em.emscripten_set_main_loop(&loopWebFunc, 0, true);
    } else {
        while (true) if (updateWindowLoop) break;
    }
}

// @--
@trusted nothrow @nogc:

void openWindow(int width, int height, IStr title, bool vsync, int fpsMax, int windowMinWidth, int windowMinHeight) {
    enum targetHtmlElementId = "canvas";

    // Create the null values.
    _backendState = cast(BackendState*) jokaMalloc(BackendState.sizeof);
    if (_backendState == null) return;
    *_backendState = BackendState.init;
    _backendState.textures.push(RlTexture());
    _backendState.fonts.push(RlFont());
    _backendState.sounds.push(RlSound());
    _backendState.viewports.push(RlViewport());

    // Setup backend and raylib.
    _backendState.vsync = vsync;
    _backendState.fpsMax = fpsMax;
    _backendState.isCursorVisible = true;
    rl.SetConfigFlags(rl.FLAG_WINDOW_RESIZABLE | (vsync ? rl.FLAG_VSYNC_HINT : 0));
    rl.SetTraceLogLevel(rl.LOG_ERROR);
    rl.InitWindow(width, height, title.toStrz().getOr());
    version (ParinNoAudio) {} else {
        rl.InitAudioDevice();
    }
    rl.SetExitKey(rl.KEY_NULL);
    rl.SetTargetFPS(fpsMax);
    rl.SetWindowMinSize(windowMinWidth, windowMinHeight);
    rl.rlSetBlendFactorsSeparate(0x0302, 0x0303, 1, 0x0303, 0x8006, 0x8006);

    version (Emscripten) {
        static extern(C) nothrow @nogc bool _webMouseCallback(int eventType, em.EmscriptenMouseEvent* mouseEvent, void* userData) {
            switch (eventType) {
                case em.EMSCRIPTEN_EVENT_MOUSEMOVE:
                    _backendState.mouseBuffer = Vec2(mouseEvent.clientX, mouseEvent.clientY);
                    return true;
                default:
                    return false;
            }
        }
        static extern(C) nothrow @nogc bool _webTouchCallback(int eventType, em.EmscriptenTouchEvent* touchEvent, void* userData) {
            switch (eventType) {
                case em.EMSCRIPTEN_EVENT_TOUCHMOVE:
                case em.EMSCRIPTEN_EVENT_TOUCHSTART:
                case em.EMSCRIPTEN_EVENT_TOUCHEND:
                    if (touchEvent.numTouches) {
                        _backendState.mouseBuffer = Vec2(touchEvent.touches[0].clientX, touchEvent.touches[0].clientY);
                    }
                    return true;
                default:
                    return false;
            }
        }
        em.emscripten_set_mousemove_callback_on_thread(targetHtmlElementId, null, true, &_webMouseCallback, em.EM_CALLBACK_THREAD_CONTEXT_CALLING_THREAD);
        em.emscripten_set_touchmove_callback_on_thread(targetHtmlElementId, null, true, &_webTouchCallback, em.EM_CALLBACK_THREAD_CONTEXT_CALLING_THREAD);
        em.emscripten_set_touchstart_callback_on_thread(targetHtmlElementId, null, true, &_webTouchCallback, em.EM_CALLBACK_THREAD_CONTEXT_CALLING_THREAD);
        em.emscripten_set_touchend_callback_on_thread(targetHtmlElementId, null, true, &_webTouchCallback, em.EM_CALLBACK_THREAD_CONTEXT_CALLING_THREAD);
    } else {
    }
}

void closeWindow() {
    freeAllTextures(false);
    freeAllFonts(false, false);
    freeAllSounds(false);
    freeAllViewports(false);

    foreach (ref buffer; _backendState.surfaceTextureBuffers) {
        if (buffer.data.id) rl.UnloadTexture(buffer.data);
    }
    foreach (ref buffer; _backendState.largeSurfaceTextures) {
        if (buffer.data.id) rl.UnloadTexture(buffer.data);
    }
    rl.MemFree(_backendState.surfaceCopyBuffer);
    jokaFree(_backendState);
    _backendState = null;

    version (ParinNoAudio) {} else {
        rl.CloseAudioDevice();
    }
    rl.CloseWindow();
}

Maybe!Surface loadSurface(IStr path, IStr file = __FILE__, Sz line = __LINE__) {
    auto image = rl.LoadImage(path.toStrz().getOr());
    if (image.data == null) return Maybe!Surface(Fault.cannotFind);
    rl.ImageFormat(&image, rl.PIXELFORMAT_UNCOMPRESSED_R8G8B8A8);

    auto result = Surface(image.width, image.height, file, line);
    jokaMemcpy(result.pixels.ptr, image.data, Rgba.sizeof * image.width * image.height);
    rl.UnloadImage(image);
    return Maybe!Surface(result);
}

Maybe!Surface loadSurface(const(ubyte)[] memory, IStr ext = ".png", IStr file = __FILE__, Sz line = __LINE__) {
    auto image = rl.LoadImageFromMemory(ext.toStrz().getOr(), memory.ptr, cast(int) memory.length);
    if (image.data == null) return Maybe!Surface(Fault.cannotFind);
    rl.ImageFormat(&image, rl.PIXELFORMAT_UNCOMPRESSED_R8G8B8A8);

    auto result = Surface(image.width, image.height, file, line);
    jokaMemcpy(result.pixels.ptr, image.data, Rgba.sizeof * image.width * image.height);
    rl.UnloadImage(image);
    return Maybe!Surface(result);
}

Maybe!ResourceId loadTexture(IStr path) {
    auto resource = rl.LoadTexture(path.toStrz().getOr());
    if (resource.id == 0) return Maybe!ResourceId(Fault.cannotFind);
    auto id = _backendState.textures.append(RlTexture(resource));
    if (id == GenIndex.invalidIndex) {
        rl.UnloadTexture(resource);
        return Maybe!ResourceId(Fault.overflow);
    }
    return Maybe!ResourceId(id);
}

Maybe!ResourceId loadTexture(const(ubyte)[] memory, IStr ext = ".png") {
    auto image = rl.LoadImageFromMemory(ext.toStrz().getOr(), memory.ptr, cast(int) memory.length);
    if (image.data == null) return Maybe!ResourceId(Fault.invalid);

    auto resource = rl.LoadTextureFromImage(image);
    rl.UnloadImage(image);
    if (resource.id == 0) return Maybe!ResourceId(Fault.cannotFind);
    auto id = _backendState.textures.append(RlTexture(resource));
    if (id == GenIndex.invalidIndex) {
        rl.UnloadTexture(resource);
        return Maybe!ResourceId(Fault.overflow);
    }
    return Maybe!ResourceId(id);
}

Maybe!ResourceId loadTexture(ref Surface surface) {
    auto resource = RlTexture(_loadTextureFromSurface(surface));
    if (resource.data.id == 0) return Maybe!ResourceId(Fault.invalid);

    auto id = _backendState.textures.append(resource);
    if (id == GenIndex.invalidIndex) {
        rl.UnloadTexture(resource.data);
        return Maybe!ResourceId(Fault.overflow);
    }
    textureSetFilter(id, surface.filter);
    textureSetWrap(id, surface.wrap);
    return Maybe!ResourceId(id);
}

void updateTexture(ResourceId id, ref Surface surface) {
    if (!textureIsValid(id) || !_hasAllPixels(surface)) return;
    auto resource = &_backendState.textures[id];
    // NOTE: Draws that are waiting would also get the new pixels.
    rl.rlDrawRenderBatchActive();

    if (resource.data.width == surface.width && resource.data.height == surface.height) {
        rl.UpdateTexture(resource.data, surface.pixels.ptr);
        if (resource.data.mipmaps > 1) rl.GenTextureMipmaps(&resource.data);
    } else {
        auto data = _loadTextureFromSurface(surface);
        if (data.id == 0) return;
        rl.UnloadTexture(resource.data);
        resource.data = data;
        textureSetFilter(id, resource.filter);
        textureSetWrap(id, resource.wrap);
    }
}

bool _hasAllPixels(ref Surface surface) {
    return surface.width > 0 && surface.height > 0 && surface.pixels.length >= cast(Sz) surface.width * surface.height;
}

rl.Texture2D _loadTextureFromSurface(ref Surface surface) {
    if (!_hasAllPixels(surface)) return rl.Texture2D();
    auto image = rl.Image();
    image.data = surface.pixels.ptr;
    image.width = surface.width;
    image.height = surface.height;
    image.mipmaps = 1;
    image.format = rl.PIXELFORMAT_UNCOMPRESSED_R8G8B8A8;
    return rl.LoadTextureFromImage(image);
}

Maybe!ResourceId loadFont(IStr path, int size, int runeSpacing, int lineSpacing, IStr32 runes) {
    auto resource = rl.LoadFontEx(path.toStrz().getOr(), size, runes.length ? cast(int*) runes.ptr : null, cast(int) runes.length);
    if (resource.texture.id == 0 || resource.texture.id == rl.GetFontDefault().texture.id) return Maybe!ResourceId(Fault.cannotFind);
    auto id = _backendState.fonts.append(RlFont(resource, runeSpacing >= 0 ? runeSpacing : 0, lineSpacing >= 0 ? lineSpacing : size));
    if (id == GenIndex.invalidIndex) {
        rl.UnloadFont(resource);
        return Maybe!ResourceId(Fault.overflow);
    }
    return Maybe!ResourceId(id);
}

Maybe!ResourceId loadFont(const(ubyte)[] memory, int size, int runeSpacing, int lineSpacing, IStr32 runes, IStr ext = ".ttf") {
    auto resource = rl.LoadFontFromMemory(ext.toStrz().getOr(), memory.ptr, cast(int) memory.length, size, runes.length ? cast(int*) runes.ptr : null, cast(int) runes.length);
    if (resource.texture.id == 0 || resource.texture.id == rl.GetFontDefault().texture.id) return Maybe!ResourceId(Fault.invalid);
    auto id = _backendState.fonts.append(RlFont(resource, runeSpacing >= 0 ? runeSpacing : 0, lineSpacing >= 0 ? lineSpacing : size));
    if (id == GenIndex.invalidIndex) {
        rl.UnloadFont(resource);
        return Maybe!ResourceId(Fault.overflow);
    }
    return Maybe!ResourceId(id);
}

Maybe!ResourceId loadFont(ResourceId texture, int tileWidth, int tileHeight) {
    if (texture.value == 0 || tileWidth <= 0|| tileHeight <= 0) return Maybe!ResourceId(Fault.invalid);
    auto oldResource = &_backendState.textures[texture];
    auto newResource = rl.Font();
    auto rowCount = textureHeight(texture) / tileHeight;
    auto colCount = textureWidth(texture) / tileWidth;
    auto maxCount = rowCount * colCount;
    if (maxCount <= 0) return Maybe!ResourceId(Fault.invalid);
    newResource.baseSize = tileHeight;
    newResource.glyphCount = maxCount;
    newResource.glyphPadding = 0;
    newResource.texture = oldResource.data;
    newResource.recs = cast(rl.Rectangle*) rl.MemAlloc(cast(uint) (maxCount * rl.Rectangle.sizeof));
    if (newResource.recs == null) {
        return Maybe!ResourceId(Fault.some);
    }
    foreach (i; 0 .. maxCount) {
        newResource.recs[i].position = Vec2((i % colCount) * tileWidth, (i / colCount) * tileHeight);
        newResource.recs[i].size = Vec2(tileWidth, tileHeight);
    }
    newResource.glyphs = cast(rl.GlyphInfo*) rl.MemAlloc(cast(uint) (maxCount * rl.GlyphInfo.sizeof));
    if (newResource.glyphs == null) {
        rl.MemFree(newResource.recs);
        return Maybe!ResourceId(Fault.some);
    }
    // NOTE: From SP to how many thing can fit in the texture and `SP + maxCount` is the last character.
    //   Values outside of ASCII can be used to add funny symbols.
    foreach (i; 0 .. maxCount) {
        newResource.glyphs[i] = rl.GlyphInfo();
        newResource.glyphs[i].value = i + 32;
    }
    auto id = _backendState.fonts.append(RlFont(newResource, 0, tileHeight));
    if (id == GenIndex.invalidIndex) {
        rl.MemFree(newResource.recs);
        rl.MemFree(newResource.glyphs);
        return Maybe!ResourceId(Fault.overflow);
    }
    _backendState.textures.remove(texture); // Remove ID, but not the resource.
    return Maybe!ResourceId(id);
}

Maybe!ResourceId loadViewport(int width, int height, Rgba color, Blend blend) {
    auto resource = RlViewport();
    resource.data = rl.LoadRenderTexture(width, height);
    if (resource.data.id == 0) return Maybe!ResourceId(Fault.cannotFind);
    resource.color = color;
    resource.blend = blend;
    auto id = _backendState.viewports.append(resource);
    if (id == GenIndex.invalidIndex) {
        rl.UnloadRenderTexture(resource.data);
        return Maybe!ResourceId(Fault.overflow);
    }
    return Maybe!ResourceId(id);
}

Maybe!ResourceId loadSound(IStr path, float volume = 1.0f, float pitch = 1.0f, bool canRepeat = false, float pitchVariance = 1.0f, bool isFullyLoaded = false) {
    version (ParinNoAudio) {
        return Maybe!ResourceId(Fault.invalid);
    } else {
        auto resource = RlSound();
        auto sound = rl.Sound();
        auto music = rl.Music();
        auto isModule = _hasSoundExtension(path, ".xm") || _hasSoundExtension(path, ".mod");
        if (isFullyLoaded || _hasSoundExtension(path, ".wav")) {
            sound = rl.LoadSound(path.toStrz().getOr());
        } else {
            music = rl.LoadMusicStream(path.toStrz().getOr());
            // NOTE: Looping is detected with the playback time and that does not work well with tiny streams.
            if (music.stream.sampleRate && !isModule && rl.GetMusicTimeLength(music) < defaultBackendMinStreamDuration) {
                sound = rl.LoadSound(path.toStrz().getOr());
            }
        }

        if (sound.stream.sampleRate) {
            if (music.stream.sampleRate) rl.UnloadMusicStream(music);
            resource.data = sound;
        } else if (music.stream.sampleRate) {
            resource.data = music;
            resource.canSeek = !isModule;
        } else {
            return Maybe!ResourceId(Fault.invalid);
        }

        auto id = _backendState.sounds.append(resource);
        if (id == GenIndex.invalidIndex) {
            if (resource.data.isType!(rl.Sound)) rl.UnloadSound(resource.data.as!(rl.Sound)());
            else rl.UnloadMusicStream(resource.data.as!(rl.Music)());
            return Maybe!ResourceId(Fault.overflow);
        }
        soundSetVolume(id, volume);
        soundSetPitch(id, pitch, true);
        soundSetCanRepeat(id, canRepeat);
        soundSetPitchVariance(id, pitchVariance);
        return Maybe!ResourceId(id);
    }
}

bool _hasSoundExtension(IStr path, IStr ext) {
    if (path.length < ext.length) return false;
    foreach (i, c; path[$ - ext.length .. $]) {
        if (toUpper(c) != toUpper(ext[i])) return false;
    }
    return true;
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
    if (id.value == 0) return Filter.init;
    auto resource = &_backendState.textures[id];
    return resource.filter;
}

void textureSetFilter(ResourceId id, Filter value) {
    if (id.value == 0) return;
    auto resource = &_backendState.textures[id];
    _setFilterWithMipmaps(resource.data, value);
    resource.filter = value;
}

Wrap textureWrap(ResourceId id) {
    if (id.value == 0) return Wrap.init;
    auto resource = &_backendState.textures[id];
    return resource.wrap;
}

void textureSetWrap(ResourceId id, Wrap value) {
    if (id.value == 0) return;
    auto resource = &_backendState.textures[id];
    rl.SetTextureWrap(resource.data, _toRl(value));
    resource.wrap = value;
}

int textureWidth(ResourceId id) {
    if (id.value == 0) return 0;
    auto resource = &_backendState.textures[id];
    return resource.data.width;
}

int textureHeight(ResourceId id) {
    if (id.value == 0) return 0;
    auto resource = &_backendState.textures[id];
    return resource.data.height;
}

Vec2 textureSize(ResourceId id) {
    if (id.value == 0) return Vec2();
    auto resource = &_backendState.textures[id];
    return Vec2(resource.data.width, resource.data.height);
}

void textureFree(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.textures[id];
    rl.UnloadTexture(resource.data);
    _backendState.textures.remove(id);
}

pragma(inline, true)
bool fontIsValid(ResourceId id) {
    return id.value != 0 && _backendState.fonts.has(id);
}

Filter fontFilter(ResourceId id) {
    if (id.value == 0) return Filter.init;
    auto resource = &_backendState.fonts[id];
    return resource.filter;
}

void fontSetFilter(ResourceId id, Filter value) {
    if (id.value == 0) return;
    auto resource = &_backendState.fonts[id];
    _setFilterWithMipmaps(resource.data.texture, value);
    resource.filter = value;
}

Wrap fontWrap(ResourceId id) {
    if (id.value == 0) return Wrap.init;
    auto resource = &_backendState.fonts[id];
    return resource.wrap;
}

void fontSetWrap(ResourceId id, Wrap value) {
    if (id.value == 0) return;
    auto resource = &_backendState.fonts[id];
    rl.SetTextureWrap(resource.data.texture, _toRl(value));
    resource.wrap = value;
}

int fontSize(ResourceId id) {
    if (id.value == 0) return 0;
    auto resource = &_backendState.fonts[id];
    return resource.data.baseSize;
}

int fontRuneSpacing(ResourceId id) {
    if (id.value == 0) return 0;
    auto resource = &_backendState.fonts[id];
    return resource.runeSpacing;
}

void fontSetRuneSpacing(ResourceId id, int value) {
    if (id.value == 0) return;
    auto resource = &_backendState.fonts[id];
    resource.runeSpacing = value;
}

int fontLineSpacing(ResourceId id) {
    if (id.value == 0) return 0;
    auto resource = &_backendState.fonts[id];
    return resource.lineSpacing;
}

void fontSetLineSpacing(ResourceId id, int value) {
    if (id.value == 0) return;
    auto resource = &_backendState.fonts[id];
    resource.lineSpacing = value;
}

GlyphInfo fontGlyphInfo(ResourceId id, int rune) {
    if (id.value == 0) return GlyphInfo();
    auto resource = &_backendState.fonts[id];
    auto glyphIndex = rl.GetGlyphIndex(resource.data, rune);
    auto info = resource.data.glyphs[glyphIndex];
    auto rect = resource.data.recs[glyphIndex];
    auto result = GlyphInfo();
    result.value = info.value;
    result.offset = IVec2(info.offsetX, info.offsetY);
    result.advanceX = info.advanceX;
    result.rect = IRect(cast(int) rect.x, cast(int) rect.y, cast(int) rect.w, cast(int) rect.h);
    return result;
}

void fontFree(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.fonts[id];
    rl.UnloadFont(resource.data);
    _backendState.fonts.remove(id);
}

pragma(inline, true)
bool soundIsValid(ResourceId id) {
    version (ParinNoAudio) {
        return false;
    } else {
        return id.value != 0 && _backendState.sounds.has(id);
    }
}

float soundVolume(ResourceId id) {
    version (ParinNoAudio) {
        return 0.0f;
    } else {
        if (id.value == 0) return 0.0f;
        auto resource = &_backendState.sounds[id];
        return resource.volume;
    }
}

void soundSetVolume(ResourceId id, float value) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        _backendState.sounds[id].fadeDuration = 0.0f;
        _applySoundVolume(id, value);
    }
}

void _applySoundVolume(ResourceId id, float value) {
    auto resource = &_backendState.sounds[id];
    resource.volume = value;
    if (resource.data.isType!(rl.Sound)) {
        rl.SetSoundVolume(resource.data.as!(rl.Sound)(), value);
    } else {
        rl.SetMusicVolume(resource.data.as!(rl.Music)(), value);
    }
    foreach (ref voice; _backendState.voices) {
        if (voice.owner == id) rl.SetSoundVolume(voice.data, value);
    }
}

float soundPan(ResourceId id) {
    version (ParinNoAudio) {
        return 0.0f;
    } else {
        if (id.value == 0) return 0.0f;
        auto resource = &_backendState.sounds[id];
        return resource.pan;
    }
}

void soundSetPan(ResourceId id, float value) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        value = min(max(value, 0.0f), 1.0f);
        resource.pan = value;
        if (resource.data.isType!(rl.Sound)) {
            rl.SetSoundPan(resource.data.as!(rl.Sound)(), _toRlPan(value));
        } else {
            rl.SetMusicPan(resource.data.as!(rl.Music)(), _toRlPan(value));
        }
        foreach (ref voice; _backendState.voices) {
            if (voice.owner == id) rl.SetSoundPan(voice.data, _toRlPan(value));
        }
    }
}

// NOTE: Raylib has left and right the other way around.
float _toRlPan(float value) {
    return 1.0f - value;
}

float soundPitch(ResourceId id) {
    version (ParinNoAudio) {
        return 0.0f;
    } else {
        if (id.value == 0) return 0.0f;
        auto resource = &_backendState.sounds[id];
        return resource.pitch;
    }
}

void soundSetPitch(ResourceId id, float value, bool canUpdatePitchVarianceBase) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        if (!(value > 0.0f)) return;
        resource.pitch = value;
        if (canUpdatePitchVarianceBase) resource.pitchVarianceBase = value;
        if (resource.data.isType!(rl.Sound)) {
            rl.SetSoundPitch(resource.data.as!(rl.Sound)(), value);
        } else {
            rl.SetMusicPitch(resource.data.as!(rl.Music)(), value);
        }
    }
}

float soundPitchVariance(ResourceId id) {
    version (ParinNoAudio) {
        return 1.0f;
    } else {
        if (id.value == 0) return 0.0f;
        auto resource = &_backendState.sounds[id];
        return resource.pitchVariance;
    }
}

void soundSetPitchVariance(ResourceId id, float value) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        auto wasVaried = resource.pitchVariance != 1.0f;
        resource.pitchVariance = value;
        if (wasVaried && value == 1.0f) soundSetPitch(id, resource.pitchVarianceBase, false);
    }
}

float soundPitchVarianceBase(ResourceId id) {
    version (ParinNoAudio) {
        return 1.0f;
    } else {
        if (id.value == 0) return 0.0f;
        auto resource = &_backendState.sounds[id];
        return resource.pitchVarianceBase;
    }
}

void soundSetPitchVarianceBase(ResourceId id, float value) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        resource.pitchVarianceBase = value;
    }
}

bool soundCanRepeat(ResourceId id) {
    version (ParinNoAudio) {
        return false;
    } else {
        if (id.value == 0) return false;
        auto resource = &_backendState.sounds[id];
        return resource.canRepeat;
    }
}

void soundSetCanRepeat(ResourceId id, bool value) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        resource.canRepeat = value;
    }
}

bool soundIsActive(ResourceId id) {
    version (ParinNoAudio) {
        return false;
    } else {
        if (id.value == 0) return false;
        auto resource = &_backendState.sounds[id];
        return resource.isActive;
    }
}

bool soundIsPaused(ResourceId id) {
    version (ParinNoAudio) {
        return false;
    } else {
        if (id.value == 0) return false;
        auto resource = &_backendState.sounds[id];
        return resource.isPaused;
    }
}

float soundTime(ResourceId id) {
    version (ParinNoAudio) {
        return 0.0f;
    } else {
        if (id.value == 0) return 0.0f;
        auto resource = &_backendState.sounds[id];
        if (resource.data.isType!(rl.Sound)) {
            return resource.time;
        } else {
            auto time = rl.GetMusicTimePlayed(resource.data.as!(rl.Music)());
            auto duration = soundDuration(id);
            // NOTE: The time of XM files does not reset after a loop.
            return duration > 0.0f ? time % duration : time;
        }
    }
}

float soundDuration(ResourceId id) {
    version (ParinNoAudio) {
        return 0.0f;
    } else {
        if (id.value == 0) return 0.0f;
        auto resource = &_backendState.sounds[id];
        if (resource.data.isType!(rl.Sound)) {
            auto data = resource.data.as!(rl.Sound)();
            if (data.stream.sampleRate == 0) return 0.0f;
            return cast(float) data.frameCount / data.stream.sampleRate;
        } else {
            return rl.GetMusicTimeLength(resource.data.as!(rl.Music)());
        }
    }
}

float soundProgress(ResourceId id) {
    version (ParinNoAudio) {
        return 0.0f;
    } else {
        if (id.value == 0) return 0.0f;
        auto duration = soundDuration(id);
        if (!(duration > 0.0f)) return 0.0f;
        return min(max(soundTime(id) / duration, 0.0f), 1.0f);
    }
}

void seekSound(ResourceId id, float seconds) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        if (!resource.canSeek) return;

        seconds = min(max(seconds, 0.0f), max(soundDuration(id) - 0.01f, 0.0f));
        auto wasPaused = resource.isPaused;
        resumeSound(id);
        // NOTE: Stop first or the old buffered audio will still play.
        auto data = resource.data.as!(rl.Music)();
        rl.StopMusicStream(data);
        rl.SeekMusicStream(data, seconds);
        if (resource.isActive) rl.PlayMusicStream(data);
        resource.time = rl.GetMusicTimePlayed(data);
        if (wasPaused) pauseSound(id);
    }
}

void fadeSoundVolume(ResourceId id, float target, float seconds) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        _cancelSoundFadeOut(id);
        if (seconds > 0.0f) _startSoundFade(id, target, seconds, false);
        else soundSetVolume(id, target);
    }
}

void fadeSoundOut(ResourceId id, float seconds) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        if (!resource.isActive && !_hasPlayingVoices(id)) return;
        // NOTE: The target is the volume that will be restored after stopping.
        auto target = resource.fadeDuration > 0.0f ? resource.fadeTarget : resource.volume;
        if (seconds > 0.0f) _startSoundFade(id, target, seconds, true);
        else stopSound(id);
    }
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

void soundFree(ResourceId id) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        stopSound(id);
        // NOTE: Voices share the sound data, so they go first.
        foreach (ref voice; _backendState.voices) {
            if (voice.owner == id) _freeVoice(voice);
        }
        _waitForAudioThread();
        if (resource.data.isType!(rl.Sound)) {
            rl.UnloadSound(resource.data.as!(rl.Sound)());
        } else {
            rl.UnloadMusicStream(resource.data.as!(rl.Music)());
        }
        _backendState.sounds.remove(id);
    }
}

void _freeVoice(ref RlVoice voice) {
    if (voice.owner.value == 0) return;
    // NOTE: Raylib can't stop a paused sound.
    rl.ResumeSound(voice.data);
    rl.StopSound(voice.data);
    _waitForAudioThread();
    rl.UnloadSoundAlias(voice.data);
    voice = RlVoice();
}

// NOTE: Raylib 5.0 frees parts of a sound while the audio thread might still use them.
//   So stop the sound and then call this before unloading it. It just locks and unlocks the mixer.
void _waitForAudioThread() {
    rl.DetachAudioMixedProcessor(null);
}

bool _hasPlayingVoices(ResourceId id) {
    foreach (ref voice; _backendState.voices) {
        if (voice.owner == id && rl.IsSoundPlaying(voice.data)) return true;
    }
    return false;
}

RlVoice* _findVoice(ResourceId id) {
    RlVoice* result;
    foreach (ref voice; _backendState.voices) {
        auto isBusy = voice.owner.value && (_backendState.sounds[voice.owner].isPaused || rl.IsSoundPlaying(voice.data));
        if (isBusy) continue;
        if (voice.owner == id) return &voice;
        if (result == null) result = &voice;
    }
    if (result == null) {
        result = &_backendState.voices[_backendState.voiceCursor];
        _backendState.voiceCursor = (_backendState.voiceCursor + 1) % defaultBackendMaxVoiceCount;
    }
    return result;
}

pragma(inline, true)
bool viewportIsValid(ResourceId id) {
    return id.value != 0 && _backendState.viewports.has(id);
}

Filter viewportFilter(ResourceId id) {
    if (id.value == 0) return Filter.init;
    auto resource = &_backendState.viewports[id];
    return resource.filter;
}

void viewportSetFilter(ResourceId id, Filter value) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    auto isEmpty = resource.data.texture.id == 0;
    if (isEmpty) return;
    rl.SetTextureFilter(resource.data.texture, _toRl(value));
    resource.filter = value;
}

Wrap viewportWrap(ResourceId id) {
    if (id.value == 0) return Wrap.init;
    auto resource = &_backendState.viewports[id];
    return resource.wrap;
}

void viewportSetWrap(ResourceId id, Wrap value) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    auto isEmpty = resource.data.texture.id == 0;
    if (isEmpty) return;
    rl.SetTextureWrap(resource.data.texture, _toRl(value));
    resource.wrap = value;
}

Blend viewportBlend(ResourceId id) {
    if (id.value == 0) return Blend();
    auto resource = &_backendState.viewports[id];
    return resource.blend;
}

void viewportSetBlend(ResourceId id, Blend value) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    resource.blend = value;
}

Rgba viewportColor(ResourceId id) {
    if (id.value == 0) return Rgba();
    auto resource = &_backendState.viewports[id];
    return resource.color;
}

void viewportSetColor(ResourceId id, Rgba value) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    resource.color = value;
}

int viewportWidth(ResourceId id) {
    if (id.value == 0) return 0;
    auto resource = &_backendState.viewports[id];
    return resource.data.texture.width;
}

int viewportHeight(ResourceId id) {
    if (id.value == 0) return 0;
    auto resource = &_backendState.viewports[id];
    return resource.data.texture.height;
}

Vec2 viewportSize(ResourceId id) {
    if (id.value == 0) return Vec2();
    auto resource = &_backendState.viewports[id];
    return Vec2(resource.data.texture.width, resource.data.texture.height);
}

bool viewportIsFirstUse(ResourceId id) {
    if (id.value == 0) return false;
    auto resource = &_backendState.viewports[id];
    return resource.isFirstUse;
}

bool viewportIsAttached(ResourceId id) {
    if (id.value == 0) return false;
    auto resource = &_backendState.viewports[id];
    return resource.isAttached;
}

void viewportResize(ResourceId id, int newWidth, int newHeight) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    auto hasSameSize = resource.data.texture.width == newWidth && resource.data.texture.height == newHeight;
    auto hasData = resource.data.texture.id != 0;
    auto hasInvalidNewSize = newWidth <= 0 || newHeight <= 0;
    if (hasSameSize) return;
    if (hasData) rl.UnloadRenderTexture(resource.data);
    if (hasInvalidNewSize) {
        resource.data = rl.RenderTexture2D();
        return;
    }
    resource.data = rl.LoadRenderTexture(newWidth, newHeight);
    // NOTE: Could feel weird, but I think it makes sense. It's new data that was never used.
    resource.isFirstUse = true;
    // NOTE: The idea is that the engine will set the filter and wrap mode, but viewport resizing is a special case, so we do it here.
    rl.SetTextureFilter(resource.data.texture, _toRl(resource.filter));
    rl.SetTextureWrap(resource.data.texture, _toRl(resource.wrap));
}

void viewportFree(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    auto hasData = resource.data.texture.id != 0;
    if (hasData) rl.UnloadRenderTexture(resource.data);
    _backendState.viewports.remove(id);
}

void beginDroppedPaths() {
    if (rl.IsFileDropped()) {
        _backendState.droppedPaths.clear();
        auto list = rl.LoadDroppedFiles();
        foreach (i; 0 .. min(list.count, defaultBackendResourcesCapacity)) {
            _backendState.droppedPaths.append(list.paths[i].strzToStr());
        }
    }
}

void endDroppedPaths() {
    // NOTE: Raylib owns the paths, so they can't be kept.
    _backendState.droppedPaths.clear();
    if (rl.IsFileDropped()) {
        // NOTE: LoadDroppedFiles just returns a global variable.
        rl.UnloadDroppedFiles(rl.LoadDroppedFiles());
    }
}

IStr[] droppedPaths() {
    return _backendState.droppedPaths.items;
}

int screenWidth() {
    return rl.GetMonitorWidth(rl.GetCurrentMonitor());
}

int screenHeight() {
    return rl.GetMonitorHeight(rl.GetCurrentMonitor());
}

int windowWidth() {
    if (isFullscreen) return screenWidth;
    else return rl.GetScreenWidth();
}

int windowHeight() {
    if (isFullscreen) return screenHeight;
    else return rl.GetScreenHeight();
}

bool isFullscreen() {
    return rl.IsWindowFullscreen();
}

void setIsFullscreen(bool value) {
    version (Emscripten) {} else {
        if (_backendState.windowIsChanging || value == isFullscreen) return;
        if (value) {
            _backendState.windowPreviousWindowWidth = rl.GetScreenWidth();
            _backendState.windowPreviousWindowHeight = rl.GetScreenHeight();
            rl.SetWindowPosition(0, 0);
            rl.SetWindowSize(screenWidth, screenHeight);
        }
        _backendState.windowChangeTime = 0.0f;
        _backendState.windowIsChanging = true;
    }
}

void _updateIsFullscreen() {
    enum changeDuration = 0.03f;

    if (!_backendState.windowIsChanging) return;
    _backendState.windowChangeTime += deltaTime;
    if (_backendState.windowChangeTime >= changeDuration) {
        if (isFullscreen) {
            // Size is first because raylib likes that. I will make raylib happy.
            rl.ToggleFullscreen();
            rl.SetWindowSize(
                _backendState.windowPreviousWindowWidth,
                _backendState.windowPreviousWindowHeight,
            );
            rl.SetWindowPosition(
                cast(int) (screenWidth * 0.5f - _backendState.windowPreviousWindowWidth * 0.5f),
                cast(int) (screenHeight * 0.5f - _backendState.windowPreviousWindowHeight * 0.5f),
            );
        } else {
            rl.ToggleFullscreen();
        }
        _backendState.windowIsChanging = false;
    }
}

bool isWindowCloseButtonPressed() {
    version (Emscripten) {
        return false;
    } else {
        return rl.WindowShouldClose();
    }
}

bool isWindowResized() {
    return rl.IsWindowResized();
}

void setWindowMinSize(int width, int height) {
    rl.SetWindowMinSize(width, height);
}

void setWindowMaxSize(int width, int height) {
    rl.SetWindowMaxSize(width, height);
}

void setWindowTitle(IStr value) {
    auto temp = value.toStrz().getOr();
    version (Emscripten) {
        em.emscripten_set_window_title(temp);
    } else {
        rl.SetWindowTitle(temp);
    }
}

Fault setWindowIconFromFiles(IStr path) {
    version (Emscripten) {
        return Fault.none;
    } else {
        auto image = rl.LoadImage(path.toStrz().getOr());
        if (image.data == null) return Fault.cannotFind;
        rl.SetWindowIcon(image);
        rl.UnloadImage(image);
        return Fault.none;
    }
}

Fault takeScreenshot(IStr path, ResourceId canvasViewportId, bool hasAlpha) {
    if (!path.endsWith(".png")) return Fault.invalid;

    version (Emscripten) {
        return Fault.none;
    } else {
        auto image = rl.Image();
        if (canvasViewportId.value == 0) {
            image = rl.LoadImageFromScreen();
            if (image.data == null) return Fault.invalid;
        } else {
            auto resource = &_backendState.viewports[canvasViewportId];
            image = rl.LoadImageFromTexture(resource.data.texture);
            if (image.data == null) return Fault.invalid;
            rl.ImageFlipVertical(&image);
        }

        if (!hasAlpha) {
            // NOTE: Set every pixel's alpha to 255 because somertimes raylib will return some transparent pixels.
            //   We don't care about it for the texture version of this function.
            int imageFormat = image.format;
            int imageWidth = image.width;
            int imageHeight = image.height;
            Rgba[] imagePixels = rl.LoadImageColors(image)[0 .. imageWidth * imageHeight];
            Rgba[] imageData = (cast(Rgba*) rl.MemAlloc(cast(int) (imagePixels.length * Rgba.sizeof)))[0 .. imagePixels.length];
            if (imageData.ptr == null) {
                rl.UnloadImageColors(imagePixels.ptr);
                rl.UnloadImage(image);
                return Fault.some;
            }
            foreach (i, pixel; imagePixels) {
                imageData[i] = pixel;
                imageData[i].a = 255;
            }
            rl.MemFree(image.data);
            image.data = imageData.ptr;
            image.width = imageWidth;
            image.height = imageHeight;
            image.format = rl.PIXELFORMAT_UNCOMPRESSED_R8G8B8A8;
            rl.ImageFormat(&image, imageFormat); // NOTE: Reformat to orignal format.
            rl.UnloadImageColors(imagePixels.ptr);
        }

        auto result = rl.ExportImage(image, path.toStrz().getOr()) ? Fault.none : Fault.cannotFind;
        rl.UnloadImage(image);
        return result;
    }
}

Maybe!ResourceId takeScreenshotAndUseAsTexture(ResourceId canvasViewportId, bool hasAlpha) {
    auto image = rl.Image();
    if (canvasViewportId.value == 0) {
        image = rl.LoadImageFromScreen();
        if (image.data == null) return Maybe!ResourceId(Fault.invalid);
    } else {
        auto resource = &_backendState.viewports[canvasViewportId];
        image = rl.LoadImageFromTexture(resource.data.texture);
        if (image.data == null) return Maybe!ResourceId(Fault.invalid);
        rl.ImageFlipVertical(&image);
    }

    if (!hasAlpha) {
        // NOTE: Set every pixel's alpha to 255 because somertimes raylib will return some transparent pixels.
        //   We don't care about it for the texture version of this function.
        int imageFormat = image.format;
        int imageWidth = image.width;
        int imageHeight = image.height;
        Rgba[] imagePixels = rl.LoadImageColors(image)[0 .. imageWidth * imageHeight];
        Rgba[] imageData = (cast(Rgba*) rl.MemAlloc(cast(int) (imagePixels.length * Rgba.sizeof)))[0 .. imagePixels.length];
        foreach (i, pixel; imagePixels) {
            imageData[i] = pixel;
            imageData[i].a = 255;
        }
        rl.MemFree(image.data);
        image.data = imageData.ptr;
        image.width = imageWidth;
        image.height = imageHeight;
        image.format = rl.PIXELFORMAT_UNCOMPRESSED_R8G8B8A8;
        rl.ImageFormat(&image, imageFormat); // NOTE: Reformat to orignal format.
        rl.UnloadImageColors(imagePixels.ptr);
    }

    auto resource = rl.LoadTextureFromImage(image);
    rl.UnloadImage(image);
    if (resource.id == 0) return Maybe!ResourceId(Fault.cannotFind);
    auto id = _backendState.textures.append(RlTexture(resource));
    if (id == GenIndex.invalidIndex) {
        rl.UnloadTexture(resource);
        return Maybe!ResourceId(Fault.overflow);
    }
    return Maybe!ResourceId(id);
}

void openUrl(IStr url) {
    rl.OpenURL(url.toStrz().getOr());
}

int fps() {
    return rl.GetFPS();
}

int fpsMax() {
    return _backendState.fpsMax;
}

void setFpsMax(int value) {
    _backendState.fpsMax = value > 0 ? value : 0;
    rl.SetTargetFPS(_backendState.fpsMax);
}

double elapsedTime() {
    return rl.GetTime();
}

float deltaTime() {
    return rl.GetFrameTime();
}

void setRandomSeed(int value) {
    rl.SetRandomSeed(value);
}

void randomize() {
    setRandomSeed(randi);
}

int randi() {
    return rl.GetRandomValue(0, int.max);
}

float randf() {
    return rl.GetRandomValue(0, int.min) / cast(float) int.min;
}

Vec2 toCanvasPoint(Vec2 point, ref Camera camera, Vec2 canvasSize) {
    return rl.GetWorldToScreen2D(point, _toRl(camera, canvasSize, Rounding.none));
}

Vec2 toScenePoint(Vec2 point, ref Camera camera, Vec2 canvasSize) {
    return rl.GetScreenToWorld2D(point, _toRl(camera, canvasSize, Rounding.none));
}

ulong elapsedTicks() {
    return _backendState.elapsedTicks;
}

bool vsync() {
    return _backendState.vsync;
}

void setVsync(bool value) {
    if (value == _backendState.vsync) return;
    _backendState.vsync = value;
    _backendState.vsyncIsChanging = true;
}

void _updateVsync() {
    if (!_backendState.vsyncIsChanging) return;
    version (Emscripten) {
        // NOTE: Will not really do something, but anyway. We try.
        if (_backendState.vsync) em.emscripten_set_main_loop_timing(em.EM_TIMING_RAF, 1);
        else em.emscripten_set_main_loop_timing(em.EM_TIMING_SETTIMEOUT, 0);
    } else {
        // TODO: I tried, but nothing I can do.
        /* gf.glfwSwapInterval(_backendState.vsync); */
    }
    _backendState.vsyncIsChanging = false;
}

bool isCursorVisible() {
    return _backendState.isCursorVisible;
}

void setIsCursorVisible(bool value) {
    version (Emscripten) {
        if (value) {}
        else em.emscripten_hide_mouse();
    } else {
        if (value) rl.ShowCursor();
        else rl.HideCursor();
    }
    _backendState.isCursorVisible = value;
}

// raylib does stuff internally.
// NOTE: No idea if this is a good name.
void pumpEvents() {
    version (Emscripten) {
        // Check the `_webMouseCallback` function.
    } else {
        auto vec = rl.GetTouchPosition(0);
        _backendState.mouseBuffer = Vec2(vec.x, vec.y);
    }
    _backendState.elapsedTicks += 1;
    _updateIsFullscreen();
    _updateVsync();
    version (ParinNoAudio) {} else {
        foreach (id; _backendState.sounds.ids) _updateSound(id);
    }
    _backendState.surfaceCursor.x = 0;
    _backendState.surfaceCursor.y = 0;
    _backendState.surfaceRowHeight = 0;
    _backendState.surfaceCurrentSlot = 0;
}

bool isDown(char key) {
    return rl.IsKeyDown(key._toRlKey());
}

bool isDown(Keyboard key) {
    return rl.IsKeyDown(key._toRl());
}

bool isDown(Mouse key) {
    return rl.IsMouseButtonDown(key._toRl());
}

bool isDown(Gamepad key, int id = 0) {
    return rl.IsGamepadButtonDown(id, key._toRl());
}

bool isPressed(char key) {
    return rl.IsKeyPressed(key._toRlKey());
}

bool isPressed(Keyboard key) {
    return rl.IsKeyPressed(key._toRl());
}

bool isPressed(Mouse key) {
    return rl.IsMouseButtonPressed(key._toRl());
}

bool isPressed(Gamepad key, int id = 0) {
    return rl.IsGamepadButtonPressed(id, key._toRl());
}

bool isReleased(char key) {
    return rl.IsKeyReleased(key._toRlKey());
}

bool isReleased(Keyboard key) {
    return rl.IsKeyReleased(key._toRl());
}

bool isReleased(Mouse key) {
    return rl.IsMouseButtonReleased(key._toRl());
}

bool isReleased(Gamepad key, int id = 0) {
    return rl.IsGamepadButtonReleased(id, key._toRl());
}

Vec2 mouse() {
    return _backendState.mouseBuffer;
}

Vec2 deltaMouse() {
    return Vec2(rl.GetMouseDelta().x, rl.GetMouseDelta().y);
}

// TODO: The value still depends on target. Fix that one day?
float deltaWheel() {
    float result = void;
    version (Emscripten) {
        result = rl.GetMouseWheelMove();
    } else version (OSX) {
        result = rl.GetMouseWheelMove();
    } else {
        result = -rl.GetMouseWheelMove();
    }
    return result;
}

Keyboard dequeuePressedKey() {
    return rl.GetKeyPressed()._toPr();
}

dchar dequeuePressedRune() {
    return rl.GetCharPressed(); // NOTE: Don't need to convert because it's not an enum.
}

float masterVolume() {
    return rl.GetMasterVolume();
}

void setMasterVolume(float value) {
    rl.SetMasterVolume(value);
}

float _nextPitch(ref RlSound resource) {
    if (resource.pitchVariance == 1.0f) return resource.pitch;
    return resource.pitchVarianceBase + (resource.pitchVarianceBase * resource.pitchVariance - resource.pitchVarianceBase) * randf;
}

void _updateSoundPitchVariance(ResourceId id) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        soundSetPitch(id, _nextPitch(_backendState.sounds[id]), false);
    }
}

void _activateSound(ResourceId id) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        resource.isActive = true;
        if (resource.data.isType!(rl.Sound)) {
            resource.time = 0.0f;
            rl.PlaySound(resource.data.as!(rl.Sound)());
        } else {
            resource.time = rl.GetMusicTimePlayed(resource.data.as!(rl.Music)());
            rl.PlayMusicStream(resource.data.as!(rl.Music)());
        }
    }
}

void _deactivateSound(ResourceId id) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        resource.isActive = false;
        resource.time = 0.0f;
        if (resource.data.isType!(rl.Sound)) {
            rl.StopSound(resource.data.as!(rl.Sound)());
        } else {
            auto data = resource.data.as!(rl.Music)();
            rl.StopMusicStream(data);
            // NOTE: Stop does not reset the time of a stream that never played.
            if (resource.canSeek) rl.SeekMusicStream(data, 0.0f);
        }
    }
}

void playSound(ResourceId id) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        _cancelSoundFadeOut(id);
        if (resource.isActive) return;
        resumeSound(id);
        _updateSoundPitchVariance(id);
        _activateSound(id);
    }
}

void playSoundOverlapped(ResourceId id) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        // NOTE: Streams can't overlap.
        if (!resource.data.isType!(rl.Sound)) {
            playSound(id);
            return;
        }

        _cancelSoundFadeOut(id);
        resumeSound(id);
        auto voice = _findVoice(id);
        if (voice.owner != id) {
            _freeVoice(*voice);
            voice.data = rl.LoadSoundAlias(resource.data.as!(rl.Sound)());
            if (voice.data.stream.buffer == null) return;
            voice.owner = id;
        }
        rl.SetSoundVolume(voice.data, resource.volume);
        rl.SetSoundPan(voice.data, _toRlPan(resource.pan));
        rl.SetSoundPitch(voice.data, _nextPitch(*resource));
        rl.PlaySound(voice.data);
    }
}

void stopSound(ResourceId id) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        _cancelSoundFadeOut(id);
        // NOTE: A stopped stream can still have a time because of seeking.
        auto canRewind = resource.isActive || soundTime(id) > 0.0f;
        resumeSound(id);
        if (canRewind) _deactivateSound(id);
        foreach (ref voice; _backendState.voices) {
            if (voice.owner == id) rl.StopSound(voice.data);
        }
    }
}

void startSound(ResourceId id) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        stopSound(id);
        playSound(id);
    }
}

void pauseSound(ResourceId id) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        if (resource.isPaused) return;
        if (!resource.isActive && !_hasPlayingVoices(id)) return;
        resource.isPaused = true;
        if (resource.data.isType!(rl.Sound)) {
            rl.PauseSound(resource.data.as!(rl.Sound)());
        } else {
            rl.PauseMusicStream(resource.data.as!(rl.Music)());
        }
        foreach (ref voice; _backendState.voices) {
            if (voice.owner == id) rl.PauseSound(voice.data);
        }
    }
}

void resumeSound(ResourceId id) {
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        if (!resource.isPaused) return;
        resource.isPaused = false;
        if (resource.data.isType!(rl.Sound)) {
            rl.ResumeSound(resource.data.as!(rl.Sound)());
        } else {
            rl.ResumeMusicStream(resource.data.as!(rl.Music)());
        }
        foreach (ref voice; _backendState.voices) {
            if (voice.owner == id) rl.ResumeSound(voice.data);
        }
    }
}

// Returns true if the sound was stopped by the fade.
bool _updateSoundFade(ResourceId id) {
    auto resource = &_backendState.sounds[id];
    resource.fadeTime += rl.GetFrameTime();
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
    version (ParinNoAudio) {} else {
        if (id.value == 0) return;
        auto resource = &_backendState.sounds[id];
        if (resource.isPaused) return;
        if (resource.fadeDuration > 0.0f && _updateSoundFade(id)) return;
        if (!resource.isActive) return;

        if (resource.data.isType!(rl.Sound)) {
            if (rl.IsSoundPlaying(resource.data.as!(rl.Sound)())) {
                resource.time = min(resource.time + rl.GetFrameTime() * resource.pitch, soundDuration(id));
                return;
            }
            resource.isActive = false;
            resource.time = 0.0f;
            if (resource.canRepeat) playSound(id);
        } else {
            auto data = resource.data.as!(rl.Music)();
            auto duration = soundDuration(id);
            auto time = rl.GetMusicTimePlayed(data);
            // NOTE: Raylib always loops streams, so we check the time to know when that happens.
            //   Small jumps back are normal, and XM files only go forward.
            auto hasLooped = duration > 0.0f && (
                resource.time - time > duration * 0.5f ||
                cast(int) (time / duration) > cast(int) (resource.time / duration)
            );
            resource.time = time;
            if (hasLooped) {
                if (!resource.canRepeat) {
                    stopSound(id);
                    return;
                }
                _updateSoundPitchVariance(id);
            }
            if (rl.IsMusicStreamPlaying(data)) rl.UpdateMusicStream(data);
        }
    }
}

void beginDrawing() {
    rl.BeginDrawing();
}

void endDrawing() {
    rl.EndDrawing();
    _backendState.largeSurfaceIsUsed[] = false;
}

void beginCamera(ref Camera camera, Vec2 canvasSize, Rounding type) {
    camera.isAttached = true;
    rl.BeginMode2D(_toRl(camera, canvasSize, type));
}

void endCamera(ref Camera camera) {
    camera.isAttached = false;
    rl.EndMode2D();
}

void beginViewport(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    auto isEmpty = resource.data.texture.id == 0;
    if (isEmpty) return;
    resource.isFirstUse = false;
    resource.isAttached = true;
    rl.BeginTextureMode(resource.data);
}

void endViewport(ResourceId id) {
    if (id.value == 0) return;
    auto resource = &_backendState.viewports[id];
    auto isEmpty = resource.data.texture.id == 0;
    if (isEmpty) return;
    resource.isAttached = false;
    rl.EndTextureMode();
}

void beginBlend(Blend blend) {
    rl.BeginBlendMode(_toRl(blend));
}

void endBlend() {
    rl.EndBlendMode();
}

void beginClip(Rect area) {
    rl.BeginScissorMode(cast(int) area.position.x, cast(int) area.position.y, cast(int) area.size.x, cast(int) area.size.y);
}

void endClip() {
    rl.EndScissorMode();
}

void clearBackground(Rgba color) {
    rl.ClearBackground(color);
}

void pushMatrix() {
    rl.rlPushMatrix();
}

void matrixTranslate(float x, float y, float z) {
    rl.rlTranslatef(x, y, z);
}

void matrixRotate(float angle, float x, float y, float z) {
    rl.rlRotatef(angle, x, y, z);
}

void matrixScale(float x, float y, float z) {
    rl.rlScalef(x, y, z);
}

void popMatrix() {
    rl.rlPopMatrix();
}

void drawRect(Rect area, Rgba color, float thickness, Vec2 origin, float rotation) {
    if (thickness < 0) {
        rl.DrawRectanglePro(area, origin, rotation, color);
    } else {
        rl.DrawRectangleLinesEx(area, thickness, color);
    }
}

void drawCirc(Circ area, Rgba color, float thickness) {
    if (thickness < 0) {
        rl.DrawCircleV(area.position, area.radius, color);
    } else {
        rl.DrawRing(area.position, area.radius - thickness, area.radius, 0.0f, 360.0f, 30, color);
    }
}

void drawLine(Line area, Rgba color, float thickness) {
    rl.DrawLineEx(area.a, area.b, thickness, color);
}

void drawSurface(ref Surface surface, Rect area, Rect target, Vec2 origin, float rotation, Rgba color) {
    if (surface.width <= 0 || surface.height <= 0) return;
    if (surface.pixels.length < cast(Sz) surface.width * surface.height) return;

    // The pixels that are needed. A negative size means that the area is flipped.
    auto areaWidth = area.size.x < 0.0f ? -area.size.x : area.size.x;
    auto areaHeight = area.size.y < 0.0f ? -area.size.y : area.size.y;
    auto x = cast(int) floor(area.position.x);
    auto y = cast(int) floor(area.position.y);
    auto w = cast(int) ceil(area.position.x + areaWidth) - x;
    auto h = cast(int) ceil(area.position.y + areaHeight) - y;
    if (w <= 0 || h <= 0) return;

    auto isInside = x >= 0 && y >= 0 && x + w <= surface.width && y + h <= surface.height;
    // NOTE: Smooth filtering also reads the pixels around the part, so it gets a border to avoid bleeding.
    auto border = surface.filter == Filter.nearest ? 0 : 1;
    if (isInside && w + border * 2 <= defaultBackendMaxSurfaceSide && h + border * 2 <= defaultBackendMaxSurfaceSide) {
        _drawSurfaceWithAtlas(surface, IRect(x, y, w, h), area, target, origin, rotation, color);
    } else {
        _drawSurfaceWithOwnTexture(surface, area, target, origin, rotation, color);
    }
}

// Only the needed part of the surface is uploaded to a shared texture.
void _drawSurfaceWithAtlas(ref Surface surface, IRect part, Rect area, Rect target, Vec2 origin, float rotation, Rgba color) {
    auto border = surface.filter == Filter.nearest ? 0 : 1;
    auto block = IVec2(part.size.x + border * 2, part.size.y + border * 2);
    // Wrap to next row.
    if (_backendState.surfaceCursor.x + block.x > defaultBackendMaxSurfaceSide) {
        _backendState.surfaceCursor.x = 0;
        _backendState.surfaceCursor.y += _backendState.surfaceRowHeight;
        _backendState.surfaceRowHeight = 0;
    }
    // Move to next texture slot if current one is full.
    if (_backendState.surfaceCursor.y + block.y > defaultBackendMaxSurfaceSide) {
        _backendState.surfaceCursor.x = 0;
        _backendState.surfaceCursor.y = 0;
        _backendState.surfaceRowHeight = 0;
        _backendState.surfaceCurrentSlot = (_backendState.surfaceCurrentSlot + 1) % defaultBackendMaxSurfaceCount;
        // If we looped through all textures, DRAWWWW!
        if (_backendState.surfaceCurrentSlot == 0) {
            rl.rlDrawRenderBatchActive();
        }
    }

    auto buffer = &_backendState.surfaceTextureBuffers[_backendState.surfaceCurrentSlot];
    if (buffer.data.id == 0) {
        *buffer = _loadSurfaceTexture(defaultBackendMaxSurfaceSide, defaultBackendMaxSurfaceSide);
        if (buffer.data.id == 0) return;
    }
    if (buffer.filter != surface.filter || buffer.wrap != surface.wrap) {
        // NOTE: Draws that are waiting would also get the new settings.
        rl.rlDrawRenderBatchActive();
        _setSurfaceTextureSettings(*buffer, surface.filter, surface.wrap);
    }

    // Rows of full width are already next to each other. Other parts have to be copied first.
    const(Rgba)* pixels = surface.pixels.ptr + cast(Sz) part.position.y * surface.width;
    if (part.size.x != surface.width || border) {
        auto count = cast(Sz) block.x * block.y;
        if (count > _backendState.surfaceCopyCapacity) {
            auto newBuffer = cast(Rgba*) rl.MemRealloc(_backendState.surfaceCopyBuffer, cast(uint) (count * Rgba.sizeof));
            if (newBuffer == null) return;
            _backendState.surfaceCopyBuffer = newBuffer;
            _backendState.surfaceCopyCapacity = count;
        }
        foreach (row; 0 .. block.y) {
            // The border repeats the pixels at the edges of the part.
            auto sourceRow = min(max(row - border, 0), part.size.y - 1);
            auto blockRow = _backendState.surfaceCopyBuffer + cast(Sz) row * block.x;
            jokaMemcpy(blockRow + border, pixels + cast(Sz) sourceRow * surface.width + part.position.x, part.size.x * Rgba.sizeof);
            if (border) {
                blockRow[0] = blockRow[1];
                blockRow[block.x - 1] = blockRow[block.x - 2];
            }
        }
        pixels = _backendState.surfaceCopyBuffer;
    }

    auto cursor = _backendState.surfaceCursor;
    rl.UpdateTextureRec(buffer.data, rl.Rectangle(cursor.x, cursor.y, block.x, block.y), pixels);
    area.position.x += cursor.x + border - part.position.x;
    area.position.y += cursor.y + border - part.position.y;
    rl.DrawTexturePro(buffer.data, area, target, origin, rotation, color);

    // Update the cursor.
    _backendState.surfaceCursor.x += block.x + 1;
    if (block.y + 1 > _backendState.surfaceRowHeight) {
        _backendState.surfaceRowHeight = block.y + 1;
    }
}

// The whole surface is uploaded to a texture with the same size. Used for big surfaces and wrapping.
void _drawSurfaceWithOwnTexture(ref Surface surface, Rect area, Rect target, Vec2 origin, float rotation, Rgba color) {
    auto slot = _findSurfaceTextureSlot(surface.width, surface.height);
    auto buffer = &_backendState.largeSurfaceTextures[slot];
    if (buffer.data.id && (buffer.data.width != surface.width || buffer.data.height != surface.height)) {
        rl.UnloadTexture(buffer.data);
        *buffer = RlTexture();
    }
    if (buffer.data.id == 0) {
        *buffer = _loadSurfaceTexture(surface.width, surface.height);
        if (buffer.data.id == 0) return;
    }
    if (buffer.filter != surface.filter || buffer.wrap != surface.wrap) {
        _setSurfaceTextureSettings(*buffer, surface.filter, surface.wrap);
    }

    _backendState.largeSurfaceIsUsed[slot] = true;
    rl.UpdateTexture(buffer.data, surface.pixels.ptr);
    rl.DrawTexturePro(buffer.data, area, target, origin, rotation, color);
}

// Returns a texture slot that is not waiting to be drawn. Prefers one with the same size.
Sz _findSurfaceTextureSlot(int width, int height) {
    foreach (i, ref buffer; _backendState.largeSurfaceTextures) {
        if (!_backendState.largeSurfaceIsUsed[i] && buffer.data.id && buffer.data.width == width && buffer.data.height == height) return i;
    }
    foreach (i, ref buffer; _backendState.largeSurfaceTextures) {
        if (buffer.data.id == 0) return i;
    }
    foreach (i, isUsed; _backendState.largeSurfaceIsUsed[]) {
        if (!isUsed) return i;
    }
    rl.rlDrawRenderBatchActive();
    _backendState.largeSurfaceIsUsed[] = false;
    return _findSurfaceTextureSlot(width, height);
}

RlTexture _loadSurfaceTexture(int width, int height) {
    auto result = RlTexture();
    auto image = rl.Image();
    image.data = rl.MemAlloc(cast(uint) (Rgba.sizeof * width * height));
    if (image.data == null) return result;
    image.width = width;
    image.height = height;
    image.mipmaps = 1;
    image.format = rl.PIXELFORMAT_UNCOMPRESSED_R8G8B8A8;
    result.data = rl.LoadTextureFromImage(image);
    rl.MemFree(image.data);
    if (result.data.id) _setSurfaceTextureSettings(result, Filter.init, Wrap.init);
    return result;
}

void _setSurfaceTextureSettings(ref RlTexture texture, Filter filter, Wrap wrap) {
    rl.SetTextureFilter(texture.data, _toRl(filter));
    rl.SetTextureWrap(texture.data, _toRl(wrap));
    texture.filter = filter;
    texture.wrap = wrap;
}

void drawTexture(ResourceId id, Rect area, Rect target, Vec2 origin, float rotation, Rgba color) {
    auto resource = &_backendState.textures[id];
    rl.DrawTexturePro(
        resource.data,
        area,
        target,
        origin,
        rotation,
        color,
    );
}

void drawViewport(ResourceId id, Rect area, Rect target, Vec2 origin, float rotation, Rgba color) {
    auto resource = &_backendState.viewports[id];
    rl.DrawTexturePro(
        resource.data.texture,
        area,
        target,
        origin,
        rotation,
        color,
    );
}

void drawRune(ResourceId id, int rune, Vec2 position, Rgba color) {
    auto resource = &_backendState.fonts[id];
    rl.DrawTextCodepoint(resource.data, rune, position, resource.data.baseSize, color);
}

pragma(inline, true) {
    rl.Camera2D _toRl(Camera from, Vec2 canvasSize, Rounding type) {
        return rl.Camera2D(
            Rect(canvasSize).origin(from.isCentered ? Hook.center : Hook.topLeft).applyRounding(type),
            from.sum.applyRounding(type),
            from.rotation,
            from.scale,
        );
    }

    // NOTE: Trilinear filtering needs mipmaps, so it is only used by `_setFilterWithMipmaps`.
    //   Things that change every frame, like viewports and surfaces, use bilinear filtering instead.
    RlFilter _toRl(Filter from) {
        with (Filter) final switch (from) {
            case nearest: return rl.TEXTURE_FILTER_POINT;
            case linear: return rl.TEXTURE_FILTER_BILINEAR;
            case trilinear: return rl.TEXTURE_FILTER_BILINEAR;
        }
    }

    RlWrap _toRl(Wrap from) {
        with (Wrap) final switch (from) {
            case clamp: return rl.TEXTURE_WRAP_CLAMP;
            case repeat: return rl.TEXTURE_WRAP_REPEAT;
        }
    }

    RlBlend _toRl(Blend from) {
        with (Blend) final switch (from) {
            case alpha: return rl.BLEND_CUSTOM_SEPARATE;
            case additive: return rl.BLEND_ADDITIVE;
            case multiplied: return rl.BLEND_MULTIPLIED;
            case add: return rl.BLEND_ADD_COLORS;
            case sub: return rl.BLEND_SUBTRACT_COLORS;
        }
    }

    RlKey _toRlKey(char from) {
        return toUpper(from);
    }

    RlKey _toRl(Keyboard from) {
        with (Keyboard) final switch (from) {
            case none: return rl.KEY_NULL;
            case apostrophe: return rl.KEY_APOSTROPHE;
            case comma: return rl.KEY_COMMA;
            case minus: return rl.KEY_MINUS;
            case period: return rl.KEY_PERIOD;
            case slash: return rl.KEY_SLASH;
            case n0: return rl.KEY_ZERO;
            case n1: return rl.KEY_ONE;
            case n2: return rl.KEY_TWO;
            case n3: return rl.KEY_THREE;
            case n4: return rl.KEY_FOUR;
            case n5: return rl.KEY_FIVE;
            case n6: return rl.KEY_SIX;
            case n7: return rl.KEY_SEVEN;
            case n8: return rl.KEY_EIGHT;
            case n9: return rl.KEY_NINE;
            case nn0: return rl.KEY_KP_0;
            case nn1: return rl.KEY_KP_1;
            case nn2: return rl.KEY_KP_2;
            case nn3: return rl.KEY_KP_3;
            case nn4: return rl.KEY_KP_4;
            case nn5: return rl.KEY_KP_5;
            case nn6: return rl.KEY_KP_6;
            case nn7: return rl.KEY_KP_7;
            case nn8: return rl.KEY_KP_8;
            case nn9: return rl.KEY_KP_9;
            case semicolon: return rl.KEY_SEMICOLON;
            case equal: return rl.KEY_EQUAL;
            case a: return rl.KEY_A;
            case b: return rl.KEY_B;
            case c: return rl.KEY_C;
            case d: return rl.KEY_D;
            case e: return rl.KEY_E;
            case f: return rl.KEY_F;
            case g: return rl.KEY_G;
            case h: return rl.KEY_H;
            case i: return rl.KEY_I;
            case j: return rl.KEY_J;
            case k: return rl.KEY_K;
            case l: return rl.KEY_L;
            case m: return rl.KEY_M;
            case n: return rl.KEY_N;
            case o: return rl.KEY_O;
            case p: return rl.KEY_P;
            case q: return rl.KEY_Q;
            case r: return rl.KEY_R;
            case s: return rl.KEY_S;
            case t: return rl.KEY_T;
            case u: return rl.KEY_U;
            case v: return rl.KEY_V;
            case w: return rl.KEY_W;
            case x: return rl.KEY_X;
            case y: return rl.KEY_Y;
            case z: return rl.KEY_Z;
            case bracketLeft: return rl.KEY_LEFT_BRACKET;
            case bracketRight: return rl.KEY_RIGHT_BRACKET;
            case backslash: return rl.KEY_BACKSLASH;
            case grave: return rl.KEY_GRAVE;
            case space: return rl.KEY_SPACE;
            case esc: return rl.KEY_ESCAPE;
            case enter: return rl.KEY_ENTER;
            case tab: return rl.KEY_TAB;
            case backspace: return rl.KEY_BACKSPACE;
            case insert: return rl.KEY_INSERT;
            case del: return rl.KEY_DELETE;
            case right: return rl.KEY_RIGHT;
            case left: return rl.KEY_LEFT;
            case down: return rl.KEY_DOWN;
            case up: return rl.KEY_UP;
            case pageUp: return rl.KEY_PAGE_UP;
            case pageDown: return rl.KEY_PAGE_DOWN;
            case home: return rl.KEY_HOME;
            case end: return rl.KEY_END;
            case capsLock: return rl.KEY_CAPS_LOCK;
            case scrollLock: return rl.KEY_SCROLL_LOCK;
            case numLock: return rl.KEY_NUM_LOCK;
            case printScreen: return rl.KEY_PRINT_SCREEN;
            case pause: return rl.KEY_PAUSE;
            case shift: return rl.KEY_LEFT_SHIFT;
            case shiftRight: return rl.KEY_RIGHT_SHIFT;
            case ctrl: return rl.KEY_LEFT_CONTROL;
            case ctrlRight: return rl.KEY_RIGHT_CONTROL;
            case alt: return rl.KEY_LEFT_ALT;
            case altRight: return rl.KEY_RIGHT_ALT;
            case win: return rl.KEY_LEFT_SUPER;
            case winRight: return rl.KEY_RIGHT_SUPER;
            case menu: return rl.KEY_KB_MENU;
            case f1: return rl.KEY_F1;
            case f2: return rl.KEY_F2;
            case f3: return rl.KEY_F3;
            case f4: return rl.KEY_F4;
            case f5: return rl.KEY_F5;
            case f6: return rl.KEY_F6;
            case f7: return rl.KEY_F7;
            case f8: return rl.KEY_F8;
            case f9: return rl.KEY_F9;
            case f10: return rl.KEY_F10;
            case f11: return rl.KEY_F11;
            case f12: return rl.KEY_F12;
        }
    }

    Keyboard _toPr(RlKey from) {
        with (Keyboard) switch (from) {
            case rl.KEY_NULL: return none;
            case rl.KEY_APOSTROPHE: return apostrophe;
            case rl.KEY_COMMA: return comma;
            case rl.KEY_MINUS: return minus;
            case rl.KEY_PERIOD: return period;
            case rl.KEY_SLASH: return slash;
            case rl.KEY_ZERO: return n0;
            case rl.KEY_ONE: return n1;
            case rl.KEY_TWO: return n2;
            case rl.KEY_THREE: return n3;
            case rl.KEY_FOUR: return n4;
            case rl.KEY_FIVE: return n5;
            case rl.KEY_SIX: return n6;
            case rl.KEY_SEVEN: return n7;
            case rl.KEY_EIGHT: return n8;
            case rl.KEY_NINE: return n9;
            case rl.KEY_KP_0: return nn0;
            case rl.KEY_KP_1: return nn1;
            case rl.KEY_KP_2: return nn2;
            case rl.KEY_KP_3: return nn3;
            case rl.KEY_KP_4: return nn4;
            case rl.KEY_KP_5: return nn5;
            case rl.KEY_KP_6: return nn6;
            case rl.KEY_KP_7: return nn7;
            case rl.KEY_KP_8: return nn8;
            case rl.KEY_KP_9: return nn9;
            case rl.KEY_SEMICOLON: return semicolon;
            case rl.KEY_EQUAL: return equal;
            case rl.KEY_A: return a;
            case rl.KEY_B: return b;
            case rl.KEY_C: return c;
            case rl.KEY_D: return d;
            case rl.KEY_E: return e;
            case rl.KEY_F: return f;
            case rl.KEY_G: return g;
            case rl.KEY_H: return h;
            case rl.KEY_I: return i;
            case rl.KEY_J: return j;
            case rl.KEY_K: return k;
            case rl.KEY_L: return l;
            case rl.KEY_M: return m;
            case rl.KEY_N: return n;
            case rl.KEY_O: return o;
            case rl.KEY_P: return p;
            case rl.KEY_Q: return q;
            case rl.KEY_R: return r;
            case rl.KEY_S: return s;
            case rl.KEY_T: return t;
            case rl.KEY_U: return u;
            case rl.KEY_V: return v;
            case rl.KEY_W: return w;
            case rl.KEY_X: return x;
            case rl.KEY_Y: return y;
            case rl.KEY_Z: return z;
            case rl.KEY_LEFT_BRACKET: return bracketLeft;
            case rl.KEY_RIGHT_BRACKET: return bracketRight;
            case rl.KEY_BACKSLASH: return backslash;
            case rl.KEY_GRAVE: return grave;
            case rl.KEY_SPACE: return space;
            case rl.KEY_ESCAPE: return esc;
            case rl.KEY_ENTER: return enter;
            case rl.KEY_TAB: return tab;
            case rl.KEY_BACKSPACE: return backspace;
            case rl.KEY_INSERT: return insert;
            case rl.KEY_DELETE: return del;
            case rl.KEY_RIGHT: return right;
            case rl.KEY_LEFT: return left;
            case rl.KEY_DOWN: return down;
            case rl.KEY_UP: return up;
            case rl.KEY_PAGE_UP: return pageUp;
            case rl.KEY_PAGE_DOWN: return pageDown;
            case rl.KEY_HOME: return home;
            case rl.KEY_END: return end;
            case rl.KEY_CAPS_LOCK: return capsLock;
            case rl.KEY_SCROLL_LOCK: return scrollLock;
            case rl.KEY_NUM_LOCK: return numLock;
            case rl.KEY_PRINT_SCREEN: return printScreen;
            case rl.KEY_PAUSE: return pause;
            case rl.KEY_LEFT_SHIFT: return shift;
            case rl.KEY_RIGHT_SHIFT: return shiftRight;
            case rl.KEY_LEFT_CONTROL: return ctrl;
            case rl.KEY_RIGHT_CONTROL: return ctrlRight;
            case rl.KEY_LEFT_ALT: return alt;
            case rl.KEY_RIGHT_ALT: return altRight;
            case rl.KEY_LEFT_SUPER: return win;
            case rl.KEY_RIGHT_SUPER: return winRight;
            case rl.KEY_KB_MENU: return menu;
            case rl.KEY_F1: return f1;
            case rl.KEY_F2: return f2;
            case rl.KEY_F3: return f3;
            case rl.KEY_F4: return f4;
            case rl.KEY_F5: return f5;
            case rl.KEY_F6: return f6;
            case rl.KEY_F7: return f7;
            case rl.KEY_F8: return f8;
            case rl.KEY_F9: return f9;
            case rl.KEY_F10: return f10;
            case rl.KEY_F11: return f11;
            case rl.KEY_F12: return f12;
            default: return none;
        }
    }

    RlKey _toRl(Mouse from) {
        with (Mouse) final switch (from) {
            case none: return rl.MOUSE_BUTTON_LEFT; // NOTE: This is funny, but works.
            case left: return rl.MOUSE_BUTTON_LEFT;
            case right: return rl.MOUSE_BUTTON_RIGHT;
            case middle: return rl.MOUSE_BUTTON_MIDDLE;
        }
    }

    RlKey _toRl(Gamepad from) {
        with (Gamepad) final switch (from) {
            case none: return rl.GAMEPAD_BUTTON_UNKNOWN;
            case left: return rl.GAMEPAD_BUTTON_LEFT_FACE_LEFT;
            case right: return rl.GAMEPAD_BUTTON_LEFT_FACE_RIGHT;
            case up: return rl.GAMEPAD_BUTTON_LEFT_FACE_UP;
            case down: return rl.GAMEPAD_BUTTON_LEFT_FACE_DOWN;
            case y: return rl.GAMEPAD_BUTTON_RIGHT_FACE_UP;
            case x: return rl.GAMEPAD_BUTTON_RIGHT_FACE_LEFT;
            case a: return rl.GAMEPAD_BUTTON_RIGHT_FACE_DOWN;
            case b: return rl.GAMEPAD_BUTTON_RIGHT_FACE_RIGHT;
            case lt: return rl.GAMEPAD_BUTTON_LEFT_TRIGGER_2;
            case lb: return rl.GAMEPAD_BUTTON_LEFT_TRIGGER_1;
            case lsb: return rl.GAMEPAD_BUTTON_LEFT_THUMB;
            case rt: return rl.GAMEPAD_BUTTON_RIGHT_TRIGGER_2;
            case rb: return rl.GAMEPAD_BUTTON_RIGHT_TRIGGER_1;
            case rsb: return rl.GAMEPAD_BUTTON_RIGHT_THUMB;
            case back: return rl.GAMEPAD_BUTTON_MIDDLE_LEFT;
            case start: return rl.GAMEPAD_BUTTON_MIDDLE_RIGHT;
            case middle: return rl.GAMEPAD_BUTTON_MIDDLE;
        }
    }

    void _setFilterWithMipmaps(ref rl.Texture2D texture, Filter value) {
        if (value == Filter.trilinear && texture.mipmaps <= 1) rl.GenTextureMipmaps(&texture);
        auto hasMipmaps = texture.mipmaps > 1;
        rl.SetTextureFilter(texture, value == Filter.trilinear && hasMipmaps ? rl.TEXTURE_FILTER_TRILINEAR : _toRl(value));
    }
}
