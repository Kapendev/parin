// ---
// Copyright 2026 Alexandros F. G. Kapretsos
// SPDX-License-Identifier: MIT
// Email: alexandroskapretsos@gmail.com
// Project: https://github.com/Kapendev/parin
// ---

/// The `engine` module functions as a lightweight 2D game engine.
module parin.engine;

import stdc = parin.joka.stdc;
import bk   = parin.backend;

public import parin.joka.game;
public import parin.joka.io;
public import parin.joka.math;
public import parin.joka.memory;
public import parin.joka.types;
public import parin.joka.ui;
public import parin.types;

EngineState* _engineState;

/// A timer with pause/resume and repeat support.
alias Timer = GTimer!elapsedTickTime;

/// Type representing the internal engine flags.
alias EngineFlags = uint;

/// A container type holding scheduled engine tasks.
alias EngineTasks = GenList!(
    Task,
    SparseList!(Task, FixedList!(SparseListItem!Task, defaultEngineEngineTasksCapacity)),
    FixedList!(Gen, defaultEngineEngineTasksCapacity)
);
/// An identifier for a scheduled engine task.
alias EngineTaskId = GenIndex;

/// The engine font identifier.
enum engineFont = FontId(ResourceId(1));
/// The second engine font identifier.
enum engineFontSmall = FontId(ResourceId(2));
/// The engine viewport identifier.
enum engineViewport = ViewportId(ResourceId(1));
/// The engine's version ID. Search `PHP_VERSION_ID` on DuckDuckGo for more information about how it works.
enum engineVersionId = 0 * 10000 + 3 * 100 + 0;

/// The engine CLI arguments struct.
enum engineCliArgsStructStr = `struct EngineCliArgs {
    bool   v;           /// Prints the version of Parin that is used.
    bool   help;        /// Prints every argument type that exists.
    bool   debugMode;   /// Starts a project in debug mode.
    bool   largeWindow; /// Opens a window that is 2X larger.
    bool   vsyncOff;    /// Disables VSync.
    bool   vsyncOn;     /// Enables VSync.
    int    fps;         /// Sets the max FPS.
    string assetsPath;  /// Sets the assets path.
}`;
/// The engine CLI argument prefix.
enum engineCliArgPrefix = "-parin=";
/// The engine CLI argument separator.
enum engineCliArgSep = "+";
/// The engine CLI argument equals symbol.
enum engineCliArgEqualsSymbol = ":";

// We use a string instead of a struct because of the help argument.
mixin(engineCliArgsStructStr);

/// The default window title.
enum defaultEngineTitle = "Parin";
/// The default window width.
enum defaultEngineWidth = 1280;
/// The default window height.
enum defaultEngineHeight = 720;
/// The default maximum frames per second (FPS).
enum defaultEngineFpsMax = 60;
/// The default minimum window width.
enum defaultEngineWindowMinWidth = 320;
/// The default minimum window height.
enum defaultEngineWindowMinHeight = 180;
/// The default window background color.
enum defaultEngineWindowBackgroundColor = gray;
/// The default minimum window size.
enum defaultEngineWindowMinSize = Vec2(defaultEngineWindowMinWidth, defaultEngineWindowMinHeight);
/// The default key that toggles debug mode.
enum defaultEngineDebugModeKey = Keyboard.f3;

/// The default engine flags.
enum defaultEngineFlags =
    EngineFlag.isUsingAssetsPath |
    EngineFlag.isInvalidTextureVisible |
    EngineFlag.isInvalidFontVisible |
    EngineFlag.isLoggingLoadOrSaveFaults |
    EngineFlag.isLoggingMemoryTrackingInfo;

/// The default message used when validating an invalid resource.
enum defaultEngineValidateErrorMessage = "Resource is invalid or was never assigned.";
/// The default format string for load error messages.
enum defaultEngineLoadErrorMessage = "ERROR({}:{}): Can't load {} from \"{}\"";
/// The default format string for save error messages.
enum defaultEngineSaveErrorMessage = "ERROR({}:{}): Can't save {} to \"{}\"";

/// The default capacity of the temporary text buffer used when loading or saving.
enum defaultEngineLoadOrSaveTextCapacity = 16 * kilobyte;
/// The default capacity of the environment arguments buffer.
enum defaultEngineEnvArgsCapacity = (64 / defaultEngineResourceScaleDenominator);
/// The default capacity of the engine tasks list.
enum defaultEngineEngineTasksCapacity = (64 / defaultEngineResourceScaleDenominator);
/// The default capacity of the assets path buffer.
enum defaultEngineAssetsPathCapacity = (8 / defaultEngineResourceScaleDenominator) * kilobyte;
/// The default capacity of the screenshot target path buffer.
enum defaultEngineScreenshotTargetPathCapacity = (2 / defaultEngineResourceScaleDenominator) * kilobyte;
/// The default capacity of the frame arena.
enum defaultEngineArenaCapacity = (4 / defaultEngineResourceScaleDenominator) * megabyte;
/// The default capacity of the depth sort buffers.
enum defaultEngineDepthSortCapacity = 32768;

/// The first default color used for debug drawing.
enum defaultEngineDebugColor1 = white.alpha(140);
/// The second default color used for debug drawing.
enum defaultEngineDebugColor2 = black.alpha(170);

///  The internal engine flags.
enum EngineFlag : EngineFlags {
    none                        = 0x000000, /// None.
    isUsingAssetsPath           = 0x000001, /// Relative paths use the assets folder as the root folder.
    isPixelSnapped              = 0x000002, /// Drawing values are floored.
    isPixelPerfect              = 0x000004, /// The engine vieport will always scale in a 1-1 pixel way.
    isInvalidTextureVisible     = 0x000008, /// Invalid textures will draw gray rectangles.
    isInvalidFontVisible        = 0x000010, /// Invalid fonts will use the engine font.
    isLoggingLoadOrSaveFaults   = 0x000020, /// Print load or save faults to stderr.
    isLoggingMemoryTrackingInfo = 0x000040, /// Print memory tracking info to stdout.
    isDebugMode                 = 0x000080, /// True if the project is in debug mode.
}

/// Depth sorting modes.
enum DepthSortMode : ubyte {
    topDown, /// Sorts with: Layer + Y + Call Order
    layered, /// Sorts with: Layer + Call Order
}

/// Internal representation of a viewport within the engine.
struct EngineViewport {
    ViewportId data; /// The viewport data.
    int lockWidth;   /// The target lock width.
    int lockHeight;  /// The target lock height.
    bool isChanging; /// The flag that triggers the new lock state.
}

/// Internal state of the engine.
struct EngineState {
    EngineFlags flags = defaultEngineFlags;
    UpdateFunc updateFunc;
    CallFunc readyFunc;
    CallFunc finishFunc;
    bool isFirstUpdate = true;
    Keyboard debugModeKey = defaultEngineDebugModeKey;
    bool debugModePreviousState;
    bool debugModeEnteringFrameState;
    bool debugModeExitingFrameState;

    ViewportInfo viewportInfoBuffer;
    Vec2 mouseBuffer;
    Vec2 wasdBuffer;
    Vec2 wasdPressedBuffer;
    Vec2 wasdReleasedBuffer;
    double elapsedTickTimeBuffer = 0.0;

    bool clipIsActive;
    Rgba windowBorderColor = black;
    Filter defaultFilter;
    Wrap defaultWrap;
    FontId defaultFont = engineFont;
    TextureId currentScreenshotTexture;
    Camera userCamera;
    ViewportId userViewport;
    Fault lastLoadOrSaveFault;
    FStr!defaultEngineAssetsPathCapacity assetsPath;
    FStr!defaultEngineScreenshotTargetPathCapacity screenshotTargetPath;
    FStr!defaultEngineScreenshotTargetPathCapacity screenshotLastFaultPath;
    IStr screenshotLastFaultFile;
    Sz screenshotLastFaultLine;
    FixedList!(IStr, defaultEngineEnvArgsCapacity) envArgsBuffer;
    EngineTasks tasks;

    DepthSortData depthSortData;
    DepthSortMode depthSortMode;
    bool depthSortActive;

    HexPalette!16 textCodePalette = pico8;
    float textCodeShakeStrength = 1.0f;
    float textCodeWaveStrength = 1.0f;

    EngineViewport viewport;
    GrowingArena arena;
}

/// A texture identifier.
struct TextureId {
    ResourceId data;

    // @--
    @safe nothrow @nogc:

    /// Checks whether the resource is valid (loaded).
    bool isValid() {
        return bk.textureIsValid(data);
    }

    /// Returns this resource if valid, or asserts with the given message if not.
    TextureId validate(IStr message = defaultEngineValidateErrorMessage) {
        return isValid ? this : assert(0, message);
    }

    /// Returns the filter mode.
    Filter filter() {
        return bk.textureFilter(data);
    }

    /// Sets the filter mode.
    void setFilter(Filter value) {
        bk.textureSetFilter(data, value);
    }

    /// Returns the wrap mode.
    Wrap wrap() {
        return bk.textureWrap(data);
    }

    /// Sets the wrap mode.
    void setWrap(Wrap value) {
        bk.textureSetWrap(data, value);
    }

    /// Returns the width in pixels.
    int width() {
        return bk.textureWidth(data);
    }

    /// Returns the height in pixels.
    int height() {
        return bk.textureHeight(data);
    }

    /// Returns the size in pixels.
    Vec2 size() {
        return bk.textureSize(data);
    }

    /// Frees the resource and resets the identifier to null.
    void free() {
        bk.textureFree(data);
        data = ResourceId();
    }
}

/// A font identifier.
struct FontId {
    ResourceId data;

    // @--
    @safe nothrow @nogc:

    /// Checks whether the resource is valid (loaded).
    bool isValid() {
        return bk.fontIsValid(data);
    }

    /// Returns this resource if valid, or asserts with the given message if not.
    FontId validate(IStr message = defaultEngineValidateErrorMessage) {
        return isValid ? this : assert(0, message);
    }

    /// Returns the filter mode.
    Filter filter() {
        return bk.fontFilter(data);
    }

    /// Sets the filter mode.
    void setFilter(Filter value) {
        bk.fontSetFilter(data, value);
    }

    /// Returns the wrap mode.
    Wrap wrap() {
        return bk.fontWrap(data);
    }

    /// Sets the wrap mode.
    void setWrap(Wrap value) {
        bk.fontSetWrap(data, value);
    }

    /// Returns the font size in pixels.
    int size() {
        return bk.fontSize(data);
    }

    /// Returns the spacing between characters in pixels.
    int runeSpacing() {
        return bk.fontRuneSpacing(data);
    }

    /// Sets the spacing between characters in pixels.
    void setRuneSpacing(int value) {
        return bk.fontSetRuneSpacing(data, value);
    }

    /// Returns the spacing between lines in pixels.
    int lineSpacing() {
        return bk.fontLineSpacing(data);
    }

    /// Sets the spacing between lines in pixels.
    void setLineSpacing(int value) {
        bk.fontSetLineSpacing(data, value);
    }

    /// Returns the glyph information for the given rune.
    GlyphInfo glyphInfo(int rune) {
        return bk.fontGlyphInfo(data, rune);
    }

    /// Frees the resource and resets the identifier to null.
    void free() {
        if (this == engineFont || this == engineFontSmall) return;
        bk.fontFree(data);
        data = ResourceId();
    }
}

/// A sound identifier.
struct SoundId {
    ResourceId data;

    // @--
    @safe nothrow @nogc:

    /// Checks whether the resource is valid (loaded). Null is invalid.
    bool isValid() {
        return bk.soundIsValid(data);
    }

    /// Returns this resource if valid, or asserts with the given message if not.
    SoundId validate(IStr message = defaultEngineValidateErrorMessage) {
        return isValid ? this : assert(0, message);
    }

    /// Returns the volume. The default value is 1.0 (normal level).
    float volume() {
        return bk.soundVolume(data);
    }

    /// Sets the volume. The default value is 1.0 (normal level).
    void setVolume(float value) {
        bk.soundSetVolume(data, value);
    }

    /// Returns the pan. The default value is 0.5 (center).
    float pan() {
        return bk.soundPan(data);
    }

    /// Sets the pan. The default value is 0.5 (center). A value of 0.0 is left and 1.0 is right.
    void setPan(float value) {
        bk.soundSetPan(data, value);
    }

    /// Returns the pitch. The default value is 1.0 (base level).
    float pitch() {
        return bk.soundPitch(data);
    }

    /// Sets the pitch. The default value is 1.0 (base level).
    void setPitch(float value, bool canUpdatePitchVarianceBase = true) {
        bk.soundSetPitch(data, value, canUpdatePitchVarianceBase);
    }

    /// Returns the pitch variance. The default value is 1.0 (no variation).
    float pitchVariance() {
        return bk.soundPitchVariance(data);
    }

    /// Sets the pitch variance. The default value is 1.0 (no variation).
    void setPitchVariance(float value) {
        bk.soundSetPitchVariance(data, value);
    }

    /// Returns the pitch variance base. The default value is 1.0 (base level).
    float pitchVarianceBase() {
        return bk.soundPitchVarianceBase(data);
    }

    /// Sets the pitch variance base. The default value is 1.0 (base level).
    void setPitchVarianceBase(float value) {
        bk.soundSetPitchVarianceBase(data, value);
    }

    /// Returns true if the sound is set to repeat.
    bool canRepeat() {
        return bk.soundCanRepeat(data);
    }

    /// Sets whether the sound should repeat.
    void setCanRepeat(bool value) {
        bk.soundSetCanRepeat(data, value);
    }

    /// Returns true if the sound is currently active (playing).
    bool isActive() {
        return bk.soundIsActive(data);
    }

    /// Returns true if the sound is currently paused.
    bool isPaused() {
        return bk.soundIsPaused(data);
    }

    /// Returns the current playback time in seconds.
    float time() {
        return bk.soundTime(data);
    }

    /// Returns the total duration in seconds.
    float duration() {
        return bk.soundDuration(data);
    }

    /// Returns the progress. The value is between 0.0 and 1.0 (inclusive).
    float progress() {
        return bk.soundProgress(data);
    }

    /// Frees the resource and resets the identifier to null.
    void free() {
        bk.soundFree(data);
        data = ResourceId();
    }
}

/// A viewport identifier.
struct ViewportId {
    ResourceId data;

    // @--
    @safe nothrow @nogc:

    /// Checks whether the resource is valid (loaded). Null is invalid.
    bool isValid() {
        return bk.viewportIsValid(data);
    }

    /// Returns this resource if valid, or asserts with the given message if not.
    ViewportId validate(IStr message = defaultEngineValidateErrorMessage) {
        return isValid ? this : assert(0, message);
    }

    /// Returns the filter mode.
    Filter filter() {
        return bk.viewportFilter(data);
    }

    /// Sets the filter mode.
    void setFilter(Filter value) {
        bk.viewportSetFilter(data, value);
    }

    /// Returns the wrap mode.
    Wrap wrap() {
        return bk.viewportWrap(data);
    }

    /// Sets the wrap mode.
    void setWrap(Wrap value) {
        bk.viewportSetWrap(data, value);
    }

    /// Returns the blend mode.
    Blend blend() {
        return bk.viewportBlend(data);
    }

    /// Sets the blend mode.
    void setBlend(Blend value) {
        return bk.viewportSetBlend(data, value);
    }

    /// Returns the color in RGBA.
    Rgba color() {
        return bk.viewportColor(data);
    }

    /// Sets the color in RGBA.
    void setColor(Rgba value) {
        bk.viewportSetColor(data, value);
    }

    /// Returns the width in pixels.
    int width() {
        return bk.viewportWidth(data);
    }

    /// Returns the height in pixels.
    int height() {
        return bk.viewportHeight(data);
    }

    /// Returns the size in pixels.
    Vec2 size() {
        return bk.viewportSize(data);
    }

    /// Returns true if the viewport has never been used (attached).
    bool isFirstUse() {
        return bk.viewportIsFirstUse(data);
    }

    /// Returns true if the viewport is attached.
    bool isAttached() {
        return bk.viewportIsAttached(data);
    }

    /// Resizes the viewport. Internally, this creates a new texture, so avoid calling it while the viewport is in use.
    void resize(int newWidth, int newHeight) {
        bk.viewportResize(data, newWidth, newHeight);
    }

    /// Frees the resource and resets the identifier to null.
    void free() {
        if (this != engineViewport) bk.viewportFree(data);
        data = ResourceId();
    }
}

/// A clipping region.
/// Designed to be used with the `with` keyword.
struct Clip {
    Rect _clipArea;

    // @--
    @safe nothrow @nogc pragma(inline, true):
    @disable this();

    this(Rect area) {
        this._clipArea = area;
        beginClip(area);
    }

    this(Vec2 position, Vec2 size) {
        this(Rect(position, size));
    }

    this(Vec2 size) {
        this(Vec2(), size);
    }

    this(float x, float y, float w, float h) {
        this(Vec2(x, y), Vec2(w, h));
    }

    this(float w, float h) {
        this(Vec2(), Vec2(w, h));
    }

    this(Vec2 position, float w, float h) {
        this(position, Vec2(w, h));
    }

    this(float x, float y, Vec2 size) {
        this(Vec2(x, y), size);
    }

    ~this() {
        endClip();
    }
}

// NOTE: Writting `Attached!Camera(camera)` would look bad, so a function is used.
struct _Attached(T) {
    T* _attachedObject;

    // @--
    @trusted nothrow @nogc:

    @disable this();

    this(ref T object) {
        this._attachedObject = &object;
        attach(*this._attachedObject);
    }

    ~this() {
        detach(*this._attachedObject);
    }
}

/// Attaches the camera for the scope and detaches automatically.
/// Designed to be used with the `with` keyword.
@trusted nothrow @nogc
_Attached!T Attached(T)(ref T object) {
    return _Attached!T(object);
}

struct DepthSortData {
    BufferList!DepthSortCommand commandBuffer;
    BufferList!DepthSortPair pairBuffer;

    // @--
    @safe nothrow @nogc:

    this(Sz length) {
        this = jokaMakeJoint!DepthSortData(length, length);
    }

    @trusted
    void free() {
        jokaFree(this.tupleof[0].ptr);
        commandBuffer.clear();
        pairBuffer.clear();
    }
}

struct DepthSortCommand {
    TextureId texture;
    Rect area;
    Vec2 position;
    DrawOptions options;
}

struct DepthSortPair {
    float y;
    ushort i;
    ubyte layer;
}

/// A depth sort. Works only with textures.
/// Designed to be used with the `with` keyword.
struct DepthSort {
    DepthSortMode _depthSortMode;

    // @--
    @safe nothrow @nogc pragma(inline, true):
    @disable this();

    this(DepthSortMode mode) {
        this._depthSortMode = mode;
        beginDepthSort(mode);
    }

    ~this() {
        endDepthSort();
    }
}

@trusted nothrow @nogc {
    extern(C)
    int _parinSortTopDown(const(void)* a, const(void)* b) {
        auto pair1 = cast(DepthSortPair*) a;
        auto pair2 = cast(DepthSortPair*) b;
        return (pair1.layer < pair2.layer || (pair1.layer == pair2.layer && (pair1.y < pair2.y || (pair1.y == pair2.y && pair1.i < pair2.i)))) ? -1 : 1;
    }

    extern(C)
    int _parinSortLayered(const(void)* a, const(void)* b) {
        auto pair1 = cast(DepthSortPair*) a;
        auto pair2 = cast(DepthSortPair*) b;
        return (pair1.layer < pair2.layer || (pair1.layer == pair2.layer && pair1.i < pair2.i)) ? -1 : 1;
    }

    IVec2 _parinTempUiTextSizeFunc(UiFont font, uint fontScale, const(char)[] text) {
        auto data = cast(FontId*) font;
        auto scale = Vec2(fontScale);
        return measureTextSize(*data, text, DrawOptions(scale)).toIVec();
    }
}

/// Opens the window with the given information.
/// Avoid calling this function manually.
@trusted nothrow @nogc
void openWindow(int width, int height, const(IStr)[] args, IStr title = defaultEngineTitle, bool vsyncOff = false) {
    _engineState = cast(EngineState*) jokaMalloc(EngineState.sizeof);
    if (_engineState == null) return;
    *_engineState = EngineState.init;
    _engineState.depthSortData = DepthSortData(defaultEngineDepthSortCapacity);
    _engineState.tasks.push(Task());
    _engineState.arena.ready(defaultEngineArenaCapacity);
    if (args.length) _engineState.assetsPath.append(pathConcat(args[0].pathDirName, "assets"));
    else version (ParinBackendWeb) _engineState.assetsPath.append("assets");

    auto engineCliArgs = EngineCliArgs(fps: defaultEngineFpsMax);
    foreach (arg; args) {
        _engineState.envArgsBuffer.append(arg);
        if (arg.startsWith(engineCliArgPrefix)) {
            auto tempArgs = arg[engineCliArgPrefix.length .. $].split(engineCliArgSep);
            foreach (tempArg; tempArgs) {
                static foreach (i, member; engineCliArgs.tupleof) {
                    if (tempArg.startsWith(member.stringof)) {
                        static if (is(typeof(engineCliArgs.tupleof[i]) == bool)) {
                            if (tempArg == member.stringof) engineCliArgs.tupleof[i] = true;
                        } else static if (is(typeof(engineCliArgs.tupleof[i]) == int)) {
                            engineCliArgs.tupleof[i] = cast(int) tempArg[tempArg.findEnd(engineCliArgEqualsSymbol) + 1 .. $].toSigned().getOr();
                        } else static if (is(typeof(engineCliArgs.tupleof[i]) == string)) {
                            engineCliArgs.tupleof[i] = cast(string) tempArg[tempArg.findEnd(engineCliArgEqualsSymbol) + 1 .. $];
                        }
                    }
                }
            }
        }
    }

    if (engineCliArgs.v)           println("Version: ", engineVersionId);
    if (engineCliArgs.help)        println(engineCliArgsStructStr);
    if (engineCliArgs.debugMode)   setIsDebugMode(true);
    if (engineCliArgs.largeWindow) { width *= 2; height *= 2; }
    if (engineCliArgs.vsyncOff)    vsyncOff = true;
    if (engineCliArgs.vsyncOn)     vsyncOff = false;
    if (engineCliArgs.assetsPath)  setAssetsPath(engineCliArgs.assetsPath);

    bk.openWindow(width, height, title, !vsyncOff, defaultEngineFpsMax, defaultEngineWindowMinWidth, defaultEngineWindowMinHeight);
    loadTexture(cast(const(ubyte)[]) import("parin_monogram.png")).loadFont(6, 12);
    loadTexture(cast(const(ubyte)[]) import("parin_minigram.png")).loadFont(3, 6);
    engineFontSmall.setRuneSpacing(1); // NOTE: Could maybe be part of `loadFont`.
    engineFontSmall.setLineSpacing(9); // NOTE: Could maybe be part of `loadFont`.
    _engineState.viewport.data = loadViewport(0, 0, defaultEngineWindowBackgroundColor);
    setFpsMax(engineCliArgs.fps);
}

/// Opens the window with the given information using C strings.
/// Avoid calling this function manually.
void openWindowC(int width, int height, int argc, IStrz* argv, IStrz title = defaultEngineTitle, bool vsyncOff = false) {
    IStr[128] argsBuffer = void;
    auto args = argsBuffer[0 .. min(argsBuffer.length, argc)];
    foreach (i, ref arg; args) arg = argv[i].strzToStr();
    openWindow(width, height, args, title.strzToStr(), vsyncOff);
}

/// Starts the main window loop. Accepts an update function and optional debug callbacks.
/// Returns when the update function returns true.
/// Avoid calling this function manually.
void updateWindow(UpdateFunc updateFunc, CallFunc readyFunc = null, CallFunc finishFunc = null) {
    static bool updateWindowLoop() {
        // Update buffers and resources.
        bk.pumpEvents();
        _updateViewportInfoBuffer();
        _updateEngineMouseBuffer(bk.mouse);
        _updateEngineWasdBuffer();

        // Begin drawing.
        bk.beginDrawing();
        if (isResolutionLocked) bk.beginViewport(_engineState.viewport.data.data);
        bk.clearBackground(_engineState.viewport.data.color);

        // Update and draw the game.
        auto result = false;
        with (ScopedArena(_engineState.arena)) {
            bk.beginDroppedPaths();
            _engineState.debugModePreviousState = isDebugMode;
            _engineState.elapsedTickTimeBuffer = elapsedTime;
            if (_engineState.isFirstUpdate) {
                if (_engineState.readyFunc) _engineState.readyFunc();
                _engineState.isFirstUpdate = false;
            }
            foreach (id; _engineState.tasks.ids) {
                if (_engineState.tasks[id].update(deltaTime)) cancelTask(id);
            }
            result = bk.isWindowCloseButtonPressed || _engineState.updateFunc(deltaTime);
            if (_engineState.debugModeKey.isPressed) toggleIsDebugMode();
            _engineState.debugModeEnteringFrameState = isDebugMode && !_engineState.debugModePreviousState;
            _engineState.debugModeExitingFrameState = !isDebugMode && _engineState.debugModePreviousState;
            bk.endDroppedPaths();
        }

        // End drawing.
        if (isResolutionLocked) {
            auto info = engineViewportInfo;
            bk.endViewport(_engineState.viewport.data.data);
            bk.clearBackground(_engineState.windowBorderColor);
            bk.drawViewport(_engineState.viewport.data.data, Rect(info.logicalSize.x, -info.logicalSize.y), info.area, Vec2(), 0.0f, white);
        }
        bk.endDrawing();

        // Screenshot code.
        if (_engineState.screenshotTargetPath.length) {
            // NOTE: The string `screenshotTargetPath` has extra metadata at the start.
            auto localIsUsingLockedResolution = _engineState.screenshotTargetPath[0] == 1 && isResolutionLocked;
            auto localHasAlpha = _engineState.screenshotTargetPath[1] == 1;
            auto localScreenshotTargetPath = _engineState.screenshotTargetPath[2 .. $];
            // NOTE: The string `_screenshotRequestPath` is created by the `requestScreenshot` function.
            //   It Indicates that we don't want to save the screenshot on disk.
            if (localScreenshotTargetPath == _screenshotRequestPath) {
                if (!_engineState.currentScreenshotTexture.isValid) {
                    auto trap = Fault.none;
                    auto data = bk.takeScreenshotAndUseAsTexture(localIsUsingLockedResolution ? _engineState.viewport.data.data : ResourceId(), localHasAlpha).get(trap);
                    if (didLoadOrSaveSucceed(trap, fmt(defaultEngineLoadErrorMessage, _engineState.screenshotLastFaultFile, _engineState.screenshotLastFaultLine, "screenshot", "[MEMORY]"))) {
                        bk.textureSetFilter(data, _engineState.defaultFilter);
                        bk.textureSetWrap(data, _engineState.defaultWrap);
                        _engineState.currentScreenshotTexture = TextureId(data);
                    } else {
                        _engineState.currentScreenshotTexture = TextureId();
                    }
                }
            } else {
                // TODO: I should maybe find a better way to do error messages.
                auto trap = bk.takeScreenshot(localScreenshotTargetPath, localIsUsingLockedResolution ? _engineState.viewport.data.data : ResourceId(), localHasAlpha);
                didLoadOrSaveSucceed(trap, fmt(defaultEngineSaveErrorMessage, _engineState.screenshotLastFaultFile, _engineState.screenshotLastFaultLine, "screenshot", _engineState.screenshotLastFaultPath[]));
            }
            _engineState.screenshotTargetPath.clear();
        }

        // Viewport code.
        if (_engineState.viewport.isChanging) {
            _engineState.viewport.data.resize(_engineState.viewport.lockWidth, _engineState.viewport.lockHeight);
            _engineState.viewport.isChanging = false;
        }

        if (result && _engineState.finishFunc) _engineState.finishFunc();
        return result;
    }

    static void closeEngine() {
        auto isLogging = isLoggingMemoryTrackingInfo;
        _engineState.arena.free();
        _engineState.depthSortData.free();
        _engineState.jokaFree();
        _engineState = null;
        bk.closeWindow();

        static if (isTrackingMemory) {
            if (isLogging && _memoryTrackingState.table.length) printf(memoryTrackingInfo);
        }
    }

    _engineState.updateFunc = updateFunc;
    _engineState.readyFunc = readyFunc;
    _engineState.finishFunc = finishFunc;
    version (ParinBackendWeb) {
        // NOTE: The loop is run by the browser, so the engine can only close after the last frame.
        bk.updateWindow!(updateWindowLoop, closeEngine);
    } else {
        bk.updateWindow!(updateWindowLoop);
        closeEngine();
    }
}

/// Draws interpolated text with the given font at the given position using the provided draw options.
/// The text is formatted from an interpolated expression string, e.g. `drawText(font, i"Score: $(score)", position)`.
Vec2 drawText(A...)(FontId font, InterpolationHeader header, A args, InterpolationFooter footer, Vec2 position, DrawOptions options = DrawOptions(), TextOptions extra = TextOptions()) {
    return drawText(font, fmt(header, args, footer), position, options, extra);
}

/// Draws interpolated text with the default font at the given position with the provided draw options.
/// The text is formatted from an interpolated expression string, e.g. `drawText(i"Score: $(score)", position)`.
/// Call `setDefaultFont` before using this function.
Vec2 drawText(A...)(InterpolationHeader header, A args, InterpolationFooter footer, Vec2 position, DrawOptions options = DrawOptions(), TextOptions extra = TextOptions()) {
    return drawText(fmt(header, args, footer), position, options, extra);
}

// @--
@safe nothrow @nogc:

/// Allocates raw memory from the frame arena.
void* frameMalloc(Sz alignment, Sz size, IStr file = __FILE__, Sz line = __LINE__) {
    return _engineState.arena.malloc(alignment, size, file, line);
}

/// Reallocates memory from the frame arena.
void* frameRealloc(Sz alignment, void* oldPtr, Sz oldSize, Sz newSize, IStr file = __FILE__, Sz line = __LINE__) {
    return _engineState.arena.realloc(alignment, oldPtr, oldSize, newSize, file, line);
}

/// Allocates uninitialized memory for a single value of type `T`.
T* frameMakeBlank(T)(IStr file = __FILE__, Sz line = __LINE__) {
    return _engineState.arena.makeBlank!T(file, line);
}

/// Allocates and initializes a single value of type `T`.
T* frameMake(T)(IStr file = __FILE__, Sz line = __LINE__) {
    return _engineState.arena.make!T(file, line);
}

/// Allocates and initializes a single value of type `T`.
T* frameMake(T)(const(T) value, IStr file = __FILE__, Sz line = __LINE__) {
    return _engineState.arena.make!T(value, file, line);
}

/// Allocates uninitialized memory for an array of type `T` with the given length.
T[] frameMakeSliceBlank(T)(Sz length, IStr file = __FILE__, Sz line = __LINE__) {
    return _engineState.arena.makeSliceBlank!T(length, file, line);
}

/// Allocates and initializes an array of type `T` with the given length.
T[] frameMakeSlice(T)(Sz length, IStr file = __FILE__, Sz line = __LINE__) {
    return _engineState.arena.makeSlice!T(length, file, line);
}

/// Allocates and initializes an array of type `T` with the given length.
T[] frameMakeSlice(T)(Sz length, const(T) value, IStr file = __FILE__, Sz line = __LINE__) {
    return _engineState.arena.makeSlice!T(length, value, file, line);
}

/// Allocates and initializes an array of type `T` with the given slice.
T[] frameMakeSlice(T)(const(T)[] values, IStr file = __FILE__, Sz line = __LINE__) {
    return _engineState.arena.makeSlice!T(values, file, line);
}

/// Resizes an array of type `T` with the given slice pointer and length.
T[] frameResizeSlice(T)(T* values, Sz oldLength, Sz newLength, IStr file = __FILE__, Sz line = __LINE__) {
    return _engineState.arena.resizeSlice!T(values, oldLength, newLength, file, line);
}

/// Returns a memory context from the frame allocator.
MemoryContext frameMemoryContext() {
    return _engineState.arena.toMemoryContext();
}

/// Allocates a temporary text buffer for this frame.
/// Each call returns a new buffer.
BStr prepareTempText(Sz capacity = defaultEngineLoadOrSaveTextCapacity, IStr file = __FILE__, Sz line = __LINE__) {
    return BStr(frameMakeSliceBlank!char(capacity, file, line));
}

/// Schedules a task to run every interval.
/// Set `count` to limit how many times it runs. Use -1 to run indefinitely.
/// If `canCallNow` is true, the task runs immediately.
EngineTaskId repeatTask(UpdateFunc func, float interval, int count = -1, bool canCallNow = false) {
    return _engineState.tasks.push(Task(interval, canCallNow ? interval : 0, func, count));
}

/// Cancels a scheduled task by its ID.
void cancelTask(EngineTaskId id) {
    if (id.value == 0 || !_engineState.tasks.has(id)) return;
    _engineState.tasks.remove(id);
}

/// Loads a surface file (PNG) with default filter and wrap modes.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
Surface loadSurface(IStr path, IStr file = __FILE__, Sz line = __LINE__) {
    auto trap = Fault.none;
    auto data = bk.loadSurface(toAssetsPath(path), file, line).get(trap);
    if (didLoadOrSaveSucceed(trap, fmt(defaultEngineLoadErrorMessage, file, line, "surface", path))) {
        data.filter = _engineState.defaultFilter;
        data.wrap = _engineState.defaultWrap;
        return data;
    }
    return Surface();
}

/// Loads a surface file (PNG) from memory with default filter and wrap modes.
Surface loadSurface(const(ubyte)[] memory, IStr ext = ".png", IStr file = __FILE__, Sz line = __LINE__) {
    auto trap = Fault.none;
    auto data = bk.loadSurface(memory, ext, file, line).get(trap);
    if (didLoadOrSaveSucceed(trap, fmt(defaultEngineLoadErrorMessage, file, line, "surface", "[MEMORY]"))) {
        data.filter = _engineState.defaultFilter;
        data.wrap = _engineState.defaultWrap;
        return data;
    }
    return Surface();
}

/// Loads a texture file (PNG) with default filter and wrap modes.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
TextureId loadTexture(IStr path, IStr file = __FILE__, Sz line = __LINE__) {
    auto trap = Fault.none;
    auto data = bk.loadTexture(toAssetsPath(path)).get(trap);
    if (didLoadOrSaveSucceed(trap, fmt(defaultEngineLoadErrorMessage, file, line, "texture", path))) {
        bk.textureSetFilter(data, _engineState.defaultFilter);
        bk.textureSetWrap(data, _engineState.defaultWrap);
        return TextureId(data);
    }
    return TextureId();
}

/// Loads a texture file (PNG) from memory with default filter and wrap modes.
TextureId loadTexture(const(ubyte)[] memory, IStr ext = ".png", IStr file = __FILE__, Sz line = __LINE__) {
    auto trap = Fault.none;
    auto data = bk.loadTexture(memory, ext).get(trap);
    if (didLoadOrSaveSucceed(trap, fmt(defaultEngineLoadErrorMessage, file, line, "texture", "[MEMORY]"))) {
        bk.textureSetFilter(data, _engineState.defaultFilter);
        bk.textureSetWrap(data, _engineState.defaultWrap);
        return TextureId(data);
    }
    return TextureId();
}

/// Loads a texture from a surface, with the filter and wrap modes of the surface.
TextureId loadTexture(ref Surface surface, IStr file = __FILE__, Sz line = __LINE__) {
    auto trap = Fault.none;
    auto data = bk.loadTexture(surface).get(trap);
    if (didLoadOrSaveSucceed(trap, fmt(defaultEngineLoadErrorMessage, file, line, "texture", "[SURFACE]"))) {
        return TextureId(data);
    }
    return TextureId();
}

/// Uploads the pixels of the surface to the texture. Call it after changing the surface.
/// Drawing a texture is faster than drawing a surface that does not change often.
void updateTexture(TextureId texture, ref Surface surface) {
    bk.updateTexture(texture.data, surface);
}

/// Loads a font file (TTF) with default filter and wrap modes.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
FontId loadFont(IStr path, int size, int runeSpacing = -1, int lineSpacing = -1, IStr32 runes = "", IStr file = __FILE__, Sz line = __LINE__) {
    auto trap = Fault.none;
    auto data = bk.loadFont(toAssetsPath(path), size, runeSpacing, lineSpacing, runes).get(trap);
    if (didLoadOrSaveSucceed(trap, fmt(defaultEngineLoadErrorMessage, file, line, "font", path))) {
        bk.fontSetFilter(data, _engineState.defaultFilter);
        bk.fontSetWrap(data, _engineState.defaultWrap);
        return FontId(data);
    }
    return FontId();
}

/// Loads a font file (TTF) from memory with default filter and wrap modes.
FontId loadFont(const(ubyte)[] memory, int size, int runeSpacing = -1, int lineSpacing = -1, IStr32 runes = "", IStr ext = ".ttf", IStr file = __FILE__, Sz line = __LINE__) {
    auto trap = Fault.none;
    auto data = bk.loadFont(memory, size, runeSpacing, lineSpacing, runes, ext).get(trap);
    if (didLoadOrSaveSucceed(trap, fmt(defaultEngineLoadErrorMessage, file, line, "font", "[MEMORY]"))) {
        bk.fontSetFilter(data, _engineState.defaultFilter);
        bk.fontSetWrap(data, _engineState.defaultWrap);
        return FontId(data);
    }
    return FontId();
}

/// Loads a font file (TTF) from a texture with default filter and wrap modes.
/// The input texture will be invalidated after loading.
FontId loadFont(TextureId texture, int tileWidth, int tileHeight, IStr file = __FILE__, Sz line = __LINE__) {
    auto trap = Fault.none;
    auto data = bk.loadFont(texture.data, tileWidth, tileHeight).get(trap);
    if (didLoadOrSaveSucceed(trap, fmt(defaultEngineLoadErrorMessage, file, line, "font", "[TEXTURE]"))) {
        bk.fontSetFilter(data, _engineState.defaultFilter);
        bk.fontSetWrap(data, _engineState.defaultWrap);
        return FontId(data);
    }
    return FontId();
}

/// Loads a sound file (WAV, OGG, MP3) with default playback settings.
/// Set `isFullyLoaded` to load the whole sound into memory, like for sound effects. Short sounds always are.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
SoundId loadSound(IStr path, float volume = 1.0f, float pitch = 1.0f, bool canRepeat = false, float pitchVariance = 1.0f, bool isFullyLoaded = false, IStr file = __FILE__, Sz line = __LINE__) {
    auto trap = Fault.none;
    auto data = bk.loadSound(toAssetsPath(path), volume, pitch, canRepeat, pitchVariance, isFullyLoaded).get(trap);
    if (didLoadOrSaveSucceed(trap, fmt(defaultEngineLoadErrorMessage, file, line, "sound", path))) {
        return SoundId(data);
    }
    return SoundId();
}

/// Loads a viewport with default filter and wrap modes.
ViewportId loadViewport(int width, int height, Rgba color, Blend blend = Blend.alpha, IStr file = __FILE__, Sz line = __LINE__) {
    auto trap = Fault.none;
    auto data = bk.loadViewport(width, height, color, blend).get(trap);
    if (didLoadOrSaveSucceed(trap, fmt(defaultEngineLoadErrorMessage, file, line, "viewport", "[MEMORY]"))) {
        bk.viewportSetFilter(data, _engineState.defaultFilter);
        bk.viewportSetWrap(data, _engineState.defaultWrap);
        return ViewportId(data);
    }
    return ViewportId();
}

/// Loads bytes from a file and returns the contents as a list.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
LStr loadBytes(IStr path, IStr file = __FILE__, Sz line = __LINE__) {
    auto result = readBytes(path.toAssetsPath());
    if (didLoadOrSaveSucceed(result.fault, fmt(defaultEngineLoadErrorMessage, file, line, "text", path))) return result.getOr();
    return LStr();
}

/// Loads bytes from a file into a temporary buffer for the current frame.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
IStr loadTempBytes(IStr path, Sz capacity = defaultEngineLoadOrSaveTextCapacity, IStr file = __FILE__, Sz line = __LINE__) {
    auto tempBytes = BStr(frameMakeSliceBlank!char(capacity, file, line));
    loadBytesIntoBuffer(path, tempBytes, file, line);
    return tempBytes.items;
}

/// Loads bytes from a file into the given buffer.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
Fault loadBytesIntoBuffer(L = LStr)(IStr path, ref L listBuffer, IStr file = __FILE__, Sz line = __LINE__) {
    auto result = readBytesIntoBuffer(path.toAssetsPath(), listBuffer);
    didLoadOrSaveSucceed(result, fmt(defaultEngineLoadErrorMessage, file, line, "bytes", path));
    return result;
}

/// Saves bytes into a file with the given content.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
Fault saveBytes(IStr path, IStr bytes, IStr file = __FILE__, Sz line = __LINE__) {
    auto result = writeBytes(path.toAssetsPath(), bytes);
    didLoadOrSaveSucceed(result, fmt(defaultEngineSaveErrorMessage, file, line, "bytes", path));
    return result;
}

/// Loads a text file and returns the contents as a list.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
LStr loadText(IStr path, IStr file = __FILE__, Sz line = __LINE__) {
    auto result = readText(path.toAssetsPath());
    if (didLoadOrSaveSucceed(result.fault, fmt(defaultEngineLoadErrorMessage, file, line, "text", path))) return result.getOr();
    return LStr();
}

/// Loads a text file into a temporary buffer for the current frame.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
IStr loadTempText(IStr path, Sz capacity = defaultEngineLoadOrSaveTextCapacity, IStr file = __FILE__, Sz line = __LINE__) {
    auto tempText = BStr(frameMakeSliceBlank!char(capacity, file, line));
    loadTextIntoBuffer(path, tempText, file, line);
    return tempText.items;
}

/// Loads a text file into the given buffer.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
Fault loadTextIntoBuffer(L = LStr)(IStr path, ref L listBuffer, IStr file = __FILE__, Sz line = __LINE__) {
    auto result = readTextIntoBuffer(path.toAssetsPath(), listBuffer);
    didLoadOrSaveSucceed(result, fmt(defaultEngineLoadErrorMessage, file, line, "text", path));
    return result;
}

/// Saves a text file with the given content.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
Fault saveText(IStr path, IStr text, IStr file = __FILE__, Sz line = __LINE__) {
    auto result = writeText(path.toAssetsPath(), text);
    didLoadOrSaveSucceed(result, fmt(defaultEngineSaveErrorMessage, file, line, "text", path));
    return result;
}

/// Saves an image taken from the given viewport.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
Fault saveScreenshot(IStr path, ViewportId viewport, bool hasAlpha, IStr file = __FILE__, Sz line = __LINE__) {
    auto result = bk.takeScreenshot(path.toAssetsPath(), viewport.data, hasAlpha);
    didLoadOrSaveSucceed(result, fmt(defaultEngineSaveErrorMessage, file, line, "viewport", path));
    return result;
}

/// Sets the path used as the assets folder.
void setAssetsPath(IStr path) {
    _engineState.assetsPath.clear();
    _engineState.assetsPath.append(path);
}

void _updateViewportInfoBuffer() {
    _engineState.viewportInfoBuffer.update(windowSize, resolution, isResolutionLocked, isPixelPerfect);
}

void _updateEngineMouseBuffer(Vec2 value) {
    auto info = &_engineState.viewportInfoBuffer;
    if (isResolutionLocked) {
        _engineState.mouseBuffer = Vec2(
            floor((value.x - (info.physicalSize.x - info.area.size.x) * 0.5f) / info.scale),
            floor((value.y - (info.physicalSize.y - info.area.size.y) * 0.5f) / info.scale),
        );
    } else {
        _engineState.mouseBuffer = value;
    }
}

void _updateEngineWasdBuffer() {
    enum moveRight = InputBinding(Gamepad.right, Keyboard.right, Keyboard.d);
    enum moveLeft  = InputBinding(Gamepad.left,  Keyboard.left,  Keyboard.a);
    enum moveDown  = InputBinding(Gamepad.down,  Keyboard.down,  Keyboard.s);
    enum moveUp    = InputBinding(Gamepad.up,    Keyboard.up,    Keyboard.w);

    _engineState.wasdBuffer         = Vec2(moveRight.isDown - moveLeft.isDown, moveDown.isDown - moveUp.isDown);
    _engineState.wasdPressedBuffer  = Vec2(moveRight.isPressed - moveLeft.isPressed , moveDown.isPressed - moveUp.isPressed);
    _engineState.wasdReleasedBuffer = Vec2(moveRight.isReleased - moveLeft.isReleased, moveDown.isReleased - moveUp.isReleased);
}



/// Returns the current path used as the assets folder.
IStr assetsPath() {
    return _engineState.assetsPath.items;
}

/// Converts a path to one within the assets folder.
/// Returns the path unchanged if it is absolute or asset paths are disabled.
IStr toAssetsPath(IStr path) {
    if (!isUsingAssetsPath || path.isAbsolutePath) return path;
    return pathConcat(assetsPath, path).pathFmt();
}

/// Returns true if the assets path is used when loading.
bool isUsingAssetsPath() {
    return cast(bool) (_engineState.flags & EngineFlag.isUsingAssetsPath);
}

/// Sets whether the assets path should be used when loading.
void setIsUsingAssetsPath(bool value) {
    _engineState.flags = value ? _engineState.flags | EngineFlag.isUsingAssetsPath : _engineState.flags & ~EngineFlag.isUsingAssetsPath;
}

/// Returns true if load or save faults should be logged.
bool isLoggingLoadOrSaveFaults() {
    return cast(bool) (_engineState.flags & EngineFlag.isLoggingLoadOrSaveFaults);
}

/// Sets whether load or save faults should be logged.
void setIsLoggingLoadOrSaveFaults(bool value) {
    _engineState.flags = value ? _engineState.flags | EngineFlag.isLoggingLoadOrSaveFaults : _engineState.flags & ~EngineFlag.isLoggingLoadOrSaveFaults;
}

/// Returns true if memory tracking logs are enabled.
bool isLoggingMemoryTrackingInfo() {
    return cast(bool) (_engineState.flags & EngineFlag.isLoggingMemoryTrackingInfo);
}

/// Enables or disables memory tracking logs.
void setIsLoggingMemoryTrackingInfo(bool value) {
    _engineState.flags = value ? _engineState.flags | EngineFlag.isLoggingMemoryTrackingInfo : _engineState.flags & ~EngineFlag.isLoggingMemoryTrackingInfo;
}

/// Returns true if debug mode is active.
bool isDebugMode() {
    return cast(bool) (_engineState.flags & EngineFlag.isDebugMode);
}

/// Returns true when entering debug mode this frame.
bool isEnteringDebugMode() {
    return _engineState.debugModeEnteringFrameState;
}

/// Returns true when exiting debug mode this frame.
bool isExitingDebugMode() {
    return _engineState.debugModeExitingFrameState;
}

/// Sets whether debug mode should be active.
void setIsDebugMode(bool value) {
    _engineState.flags = value ? _engineState.flags | EngineFlag.isDebugMode : _engineState.flags & ~EngineFlag.isDebugMode;
    // NOTE: Copy-paste from update window function.
    _engineState.debugModeEnteringFrameState = isDebugMode && !_engineState.debugModePreviousState;
    _engineState.debugModeExitingFrameState = !isDebugMode && _engineState.debugModePreviousState;
}

/// Toggles the debug mode on or off.
void toggleIsDebugMode() {
    setIsDebugMode(!isDebugMode);
}

/// Sets the key that toggles debug mode.
void setDebugModeKey(Keyboard value) {
    _engineState.debugModeKey = value;
}

/// Returns true if the window was resized.
bool isWindowResized() {
    return bk.isWindowResized;
}

/// Sets the minimum size of the window.
void setWindowMinSize(int width, int height) {
    bk.setWindowMinSize(width, height);
}

/// Sets the maximum size of the window.
void setWindowMaxSize(int width, int height) {
    bk.setWindowMaxSize(width, height);
}

/// Returns the current background color (fill color) of the window.
Rgba windowBackgroundColor() {
    return _engineState.viewport.data.color;
}

/// Sets the background color (fill color) of the window.
void setWindowBackgroundColor(Rgba value) {
    _engineState.viewport.data.setColor(value);
}

/// Returns the current color of the window borders shown when the aspect ratio is fixed.
Rgba windowBorderColor() {
    return _engineState.windowBorderColor;
}

/// Sets the color of the window borders shown when the aspect ratio is fixed.
void setWindowBorderColor(Rgba value) {
    _engineState.windowBorderColor = value;
}

/// Sets the title of the window.
void setWindowTitle(IStr value) {
    bk.setWindowTitle(value);
}

/// Sets the window icon using an texture file (PNG).
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
Fault setWindowIconFromFiles(IStr path) {
    return bk.setWindowIconFromFiles(path.toAssetsPath());
}

/// Returns the current screen width.
int screenWidth() {
    return bk.screenWidth;
}

/// Returns the current screen height.
int screenHeight() {
    return bk.screenHeight;
}

/// Returns the current screen size.
Vec2 screenSize() {
    return Vec2(bk.screenWidth, bk.screenHeight);
}

/// Returns the current window width.
int windowWidth() {
    return bk.windowWidth;
}

/// Returns the current window height.
int windowHeight() {
    return bk.windowHeight;
}

/// Returns the current window size.
Vec2 windowSize() {
    return Vec2(bk.windowWidth, bk.windowHeight);
}

/// Returns the current resolution width.
int resolutionWidth() {
    return isResolutionLocked ? _engineState.viewport.lockWidth : windowWidth;
}

/// Returns the current resolution height.
int resolutionHeight() {
    return isResolutionLocked ? _engineState.viewport.lockHeight : windowHeight;
}

/// Returns the current resolution.
Vec2 resolution() {
    return Vec2(resolutionWidth, resolutionHeight);
}

/// Returns true if the resolution is locked.
bool isResolutionLocked() {
    return _engineState.viewport.lockWidth != 0 && _engineState.viewport.lockHeight != 0;
}

/// Locks the resolution to the given width and height.
void lockResolution(int width, int height) {
    if (width <= 0 || height <= 0) {
        _engineState.viewport.lockWidth = 0;
        _engineState.viewport.lockHeight = 0;
    } else {
        _engineState.viewport.lockWidth = width;
        _engineState.viewport.lockHeight = height;
    }
    _engineState.viewport.isChanging = true;
}

/// Unlocks the resolution.
void unlockResolution() {
    lockResolution(0, 0);
}

/// Toggles resolution lock using the specified width and height.
void toggleResolution(int width, int height) {
    if (isResolutionLocked) unlockResolution();
    else lockResolution(width, height);
}

/// Returns information about the engine viewport, including its size and position.
ViewportInfo engineViewportInfo() {
    return _engineState.viewportInfoBuffer;
}

/// Returns true if the application is in fullscreen mode.
bool isFullscreen() {
    return bk.isFullscreen;
}

/// Sets whether the application should be in fullscreen mode.
void setIsFullscreen(bool value) {
    bk.setIsFullscreen(value);
}

/// Toggles fullscreen mode.
void toggleIsFullscreen() {
    setIsFullscreen(!isFullscreen);
}

/// Returns true if the cursor is visible.
bool isCursorVisible() {
    return bk.isCursorVisible;
}

/// Sets whether the cursor should be visible.
void setIsCursorVisible(bool value) {
    bk.setIsCursorVisible(value);
}

/// Toggles cursor visibility.
void toggleIsCursorVisible() {
    setIsCursorVisible(!isCursorVisible);
}

/// Returns the current frames per second (FPS).
int fps() {
    return bk.fps;
}

/// Returns the maximum frames per second (FPS).
int fpsMax() {
    return bk.fpsMax;
}

/// Sets the maximum frames per second (FPS).
void setFpsMax(int value) {
    bk.setFpsMax(value > 0 ? value : 0);
}

/// Returns the vertical synchronization (VSync) state.
bool vsync() {
    return bk.vsync;
}

/// Sets the vertical synchronization (VSync) state.
void setVsync(bool value) {
    bk.setVsync(value);
}

/// Returns the total elapsed time since the application started. Prefer using `elapsedTickTime`.
double elapsedTime() {
    return bk.elapsedTime;
}

/// Returns the total elapsed time since the application started, at the start of the current tick.
double elapsedTickTime() {
    return _engineState.elapsedTickTimeBuffer;
}

/// Returns the total number of ticks since the application started.
ulong elapsedTicks() {
    return bk.elapsedTicks;
}

/// Returns the time elapsed since the last frame.
float deltaTime() {
    return bk.deltaTime;
}

/// Returns a random integer between 0 and int.max (inclusive).
int randi() {
    return bk.randi;
}

/// Returns a random float between 0.0 and 1.0 (inclusive).
float randf() {
    return bk.randf;
}

/// Randomizes the seed of the random number generator.
void randomize() {
    bk.randomize();
}

/// Sets the random number generator seed to the given value.
void setRandomSeed(int value) {
    bk.setRandomSeed(value);
}

/// Returns the default filter mode used for textures, fonts and viewports.
Filter defaultFilter() {
    return _engineState.defaultFilter;
}

/// Sets the default filter mode used for textures, fonts and viewports.
void setDefaultFilter(Filter value) {
    _engineState.defaultFilter = value;
}

/// Returns the default wrap mode used for textures, fonts and viewports.
Wrap defaultWrap() {
    return _engineState.defaultWrap;
}

/// Sets the default wrap mode used for textures, fonts and viewports.
void setDefaultWrap(Wrap value) {
    _engineState.defaultWrap = value;
}

/// Returns the default font used for null fonts.
FontId defaultFont() {
    return _engineState.defaultFont;
}

/// Sets the default font used for null fonts.
void setDefaultFont(FontId value) {
    _engineState.defaultFont = value;
}

/// The default 16-color palette used by text codes.
enum defaultTextCodePalette = pico8;

/// Returns the 16-color palette used by text codes.
@trusted nothrow @nogc
HexPalette!16 textCodePalette() {
    return _engineState.textCodePalette;
}

/// Sets the 16-color palette used by text codes.
@trusted nothrow @nogc
void setTextCodePalette(HexPalette!16 value) {
    _engineState.textCodePalette = value;
}

/// Returns the shake strength used by text codes.
@trusted nothrow @nogc
float textCodeShakeStrength() {
    return _engineState.textCodeShakeStrength;
}

/// Sets the shake strength used by text codes.
@trusted nothrow @nogc
void setTextCodeShakeStrength(float value) {
    _engineState.textCodeShakeStrength = value;
}

/// Returns the wave strength used by text codes.
@trusted nothrow @nogc
float textCodeWaveStrength() {
    return _engineState.textCodeWaveStrength;
}

/// Sets the wave strength used by text codes.
@trusted nothrow @nogc
void setTextCodeWaveStrength(float value) {
    _engineState.textCodeWaveStrength = value;
}


/// Returns true if drawing is done when using a null texture.
bool isInvalidTextureVisible() {
    return cast(bool) (_engineState.flags & EngineFlag.isInvalidTextureVisible);
}

/// Sets whether drawing should be done when using a null texture.
void setIsInvalidTextureVisible(bool value) {
    _engineState.flags = value ? _engineState.flags | EngineFlag.isInvalidTextureVisible : _engineState.flags & ~EngineFlag.isInvalidTextureVisible;
}

/// Returns true if drawing is done when using a null font.
bool isInvalidFontVisible() {
    return cast(bool) (_engineState.flags & EngineFlag.isInvalidFontVisible);
}

/// Sets whether drawing should be done when using a null font.
void setIsInvalidFontVisible(bool value) {
    _engineState.flags = value ? _engineState.flags | EngineFlag.isInvalidFontVisible : _engineState.flags & ~EngineFlag.isInvalidFontVisible;
}

/// Returns true if drawing is snapped to pixel coordinates.
bool isPixelSnapped() {
    return cast(bool) (_engineState.flags & EngineFlag.isPixelSnapped);
}

/// Sets whether drawing should snap to pixel coordinates.
void setIsPixelSnapped(bool value) {
    _engineState.flags = value ? _engineState.flags | EngineFlag.isPixelSnapped : _engineState.flags & ~EngineFlag.isPixelSnapped;
}

/// Returns true if drawing is pixel-perfect.
bool isPixelPerfect() {
    return cast(bool) (_engineState.flags & EngineFlag.isPixelPerfect);
}

/// Sets whether drawing should be pixel-perfect.
void setIsPixelPerfect(bool value) {
    _engineState.flags = value ? _engineState.flags | EngineFlag.isPixelPerfect : _engineState.flags & ~EngineFlag.isPixelPerfect;
}

@safe nothrow @nogc
bool _parseTextCode(IStr text, ref Sz i, ref Rgba color, ref bool shake, ref bool wave, ref bool rainbow, Rgba baseColor) {
    if (i + 2 >= text.length || text[i] != '\\' || text[i + 1] != '^') return false;
    auto cmdIndex = i + 2;
    auto cmd = text[cmdIndex];
    if (cmd == 'r') {
        color = baseColor;
        shake = false;
        wave = false;
        rainbow = false;
        i += 3;
        return true;
    }
    if (cmd == 'c') {
        if (cmdIndex + 1 >= text.length) return false;
        auto hex = text[cmdIndex + 1];
        uint value = 0;
        if (hex >= '0' && hex <= '9') value = cast(uint) (hex - '0');
        else if (hex >= 'a' && hex <= 'f') value = cast(uint) (hex - 'a' + 10);
        else if (hex >= 'A' && hex <= 'F') value = cast(uint) (hex - 'A' + 10);
        else return false;
        color = toRgb(_engineState.textCodePalette[value]);
        i += 4;
        return true;
    }
    if (cmd == 's' || cmd == 'w' || cmd == 'n') {
        if (cmdIndex + 1 >= text.length) return false;
        auto mode = text[cmdIndex + 1];
        if (mode != '0' && mode != '1') return false;
        auto on = mode == '1';
        if (cmd == 's') shake = on;
        if (cmd == 'w') wave = on;
        if (cmd == 'n') rainbow = on;
        i += 4;
        return true;
    }
    return false;
}

/// Returns the size of the text.
@trusted
Vec2 measureTextSize(FontId font, IStr text, DrawOptions options = DrawOptions(), TextOptions extra = TextOptions()) {
    if (!font.isValid) return Vec2();

    auto color = options.color;
    auto shake = false;
    auto wave = false;
    auto rainbow = false;
    auto textWidth = 0;
    auto textMaxWidth = 0;
    auto textHeight = font.size;
    Sz i = 0;
    while (i < text.length) {
        if (_parseTextCode(text, i, color, shake, wave, rainbow, options.color)) continue;
        auto codepoint = decodeCodepoint(text, i);
        if (codepoint.value == '\n') {
            if (textMaxWidth < textWidth) textMaxWidth = textWidth;
            textWidth = 0;
            textHeight += font.lineSpacing;
        } else {
            auto glyphInfo = font.glyphInfo(codepoint.value);
            textWidth += glyphInfo.advanceX ? glyphInfo.advanceX + font.runeSpacing : glyphInfo.rect.w + glyphInfo.offset.x + font.runeSpacing;
        }
        i += codepoint.size;
    }
    if (textMaxWidth < textWidth) textMaxWidth = textWidth;
    if (textMaxWidth < extra.alignmentWidth) textMaxWidth = extra.alignmentWidth;
    return Vec2(textMaxWidth * options.scale.x, textHeight * options.scale.y).floor();
}

/// Converts a scene point to a canvas point using the given camera and resolution.
Vec2 toCanvasPoint(Vec2 point, ref Camera camera) {
    return bk.toCanvasPoint(point, camera, resolution);
}

/// Converts a scene point to a canvas point using the given camera and canvas size.
Vec2 toCanvasPoint(Vec2 point, ref Camera camera, Vec2 canvasSize) {
    return bk.toCanvasPoint(point, camera, canvasSize);
}

/// Converts a canvas point to a scene point using the given camera and resolution.
Vec2 toScenePoint(Vec2 point, ref Camera camera) {
    return bk.toScenePoint(point, camera, resolution);
}

/// Converts a canvas point to a scene point using the given camera and canvas size.
Vec2 toScenePoint(Vec2 point, ref Camera camera, Vec2 canvasSize) {
    return bk.toScenePoint(point, camera, canvasSize);
}

/// Returns the arguments this application was started with.
IStr[] envArgs() {
    return _engineState.envArgsBuffer.items;
}

/// Returns the dropped paths from the current frame.
IStr[] droppedPaths() {
    return bk.droppedPaths;
}

/// Takes a screenshot and saves it to the given path.
/// Uses the assets path unless the input starts with `/` or `\`, or `isUsingAssetsPath` is false.
/// Path separators are normalized to the platform's native format.
void takeScreenshot(IStr path, bool isUsingLockedResolution = false, bool hasAlpha = false, IStr file = __FILE__, Sz line = __LINE__) {
    if (path.length == 0) return;
    _engineState.screenshotTargetPath.clear();
    _engineState.screenshotTargetPath.append(isUsingLockedResolution ? 1 : 0);
    _engineState.screenshotTargetPath.append(hasAlpha ? 1 : 0);
    _engineState.screenshotTargetPath.append(path.toAssetsPath());
    if (!_engineState.screenshotTargetPath[].endsWith(".png")) {
        _engineState.screenshotTargetPath.append(".png");
    }
    _engineState.screenshotLastFaultFile = file;
    _engineState.screenshotLastFaultLine = line;
    _engineState.screenshotLastFaultPath.clear();
    _engineState.screenshotLastFaultPath.append(path);
    if (!_engineState.screenshotLastFaultPath[].endsWith(".png")) {
        _engineState.screenshotLastFaultPath.append(".png");
    }
}

enum _screenshotRequestPath = "[SCREENSHOT]";

/// Takes a screenshot and creates a texture from it that can be used with the `getRequestedScreenshot` function.
void requestScreenshot(bool isUsingLockedResolution = false, bool hasAlpha = false, IStr file = __FILE__, Sz line = __LINE__) {
    _engineState.screenshotTargetPath.clear();
    _engineState.screenshotTargetPath.append(isUsingLockedResolution ? 1 : 0);
    _engineState.screenshotTargetPath.append(hasAlpha ? 1 : 0);
    _engineState.screenshotTargetPath.append(_screenshotRequestPath);
    _engineState.screenshotLastFaultFile = file;
    _engineState.screenshotLastFaultLine = line;
    _engineState.screenshotLastFaultPath.clear();
}

/// Returns the texture created by the last screenshot request, if available (true).
/// When `canFreeGivenTexture` is true, the existing texture in `result` is freed.
bool getRequestedScreenshot(ref TextureId result, bool canFreeGivenTexture) {
    if (_engineState.currentScreenshotTexture.isValid) {
        if (canFreeGivenTexture) result.free();
        result = _engineState.currentScreenshotTexture;
        _engineState.currentScreenshotTexture = TextureId();
        return true;
    }
    return false;
}

/// Opens a URL in the default web browser.
void openUrl(IStr url) {
    bk.openUrl(url);
}

/// Returns the last fault from a load or save call.
Fault lastLoadOrSaveFault() {
    return _engineState.lastLoadOrSaveFault;
}

/// Helper for checking the result of a load or save call.
/// Returns true if the fault is none, false otherwise.
bool didLoadOrSaveSucceed(Fault fault, IStr message) {
    if (fault == Fault.none) return true;
    _engineState.lastLoadOrSaveFault = fault;
    if (isLoggingLoadOrSaveFaults) printf!(StdStream.error)("{}{}", message, eol);
    return false;
}

/// Returns the number of loaded textures.
Sz textureIdCount() {
    return bk.textureCount;
}

/// Returns the number of loaded fonts.
Sz fontIdCount() {
    return bk.fontCount - 2;
}

/// Returns the number of loaded sounds.
Sz soundIdCount() {
    return bk.soundCount;
}

/// Returns the number of loaded viewports.
Sz viewportIdCount() {
    return bk.viewportCount - 1;
}

/// Frees all loaded textures.
void freeAllTextureIds() {
    bk.freeAllTextures(false);
}

/// Frees all loaded fonts.
void freeAllFontIds() {
    bk.freeAllFonts(true, true);
}

/// Frees all loaded sounds.
void freeAllSoundIds() {
    bk.freeAllSounds(false);
}

/// Frees all loaded viewports.
void freeAllViewportIds() {
    bk.freeAllViewports(true);
}

/// Frees all loaded textures, fonts, sounds, and viewports.
void freeAllResourceIds() {
    freeAllTextureIds();
    freeAllFontIds();
    freeAllSoundIds();
    freeAllViewportIds();
}

/// Clears all engine tasks.
void clearAllEngineTasks() {
    // NOTE: The first task is a placeholder.
    foreach (id; _engineState.tasks.ids) {
        if (id.value != 0) _engineState.tasks.remove(id);
    }
}

/// Returns the current mouse position on the window.
Vec2 mouse() {
    return _engineState.mouseBuffer;
}

/// Returns the change in mouse position since the last frame.
Vec2 deltaMouse() {
    return bk.deltaMouse;
}

/// Returns the change in mouse wheel position since the last frame.
float deltaWheel() {
    return bk.deltaWheel;
}

/// Returns true if the specified character is currently pressed.
bool isDown(char key) {
    return key ? bk.isDown(key) : false;
}

/// Returns true if one of the specified characters is currently pressed.
bool isDown(IStr keys) {
    foreach (key; keys) if (key.isDown) return true;
    return false;
}

/// Returns true if one of the specified keyboard keys is currently pressed.
bool isDown(const(Keyboard) key1, const(Keyboard)[] keys...) {
    if (key1 && bk.isDown(key1)) return true;
    foreach (key; keys) if (key && bk.isDown(key)) return true;
    return false;
}

/// Returns true if the specified mouse button is currently pressed.
bool isDown(Mouse key) {
    return key ? bk.isDown(key) : false;
}

/// Returns true if the specified gamepad button is currently pressed.
bool isDown(Gamepad key, int id = 0) {
    return key ? bk.isDown(key, id) : false;
}

/// Returns true if any of the keyboard keys or the gamepad button in the specified binding is currently pressed.
bool isDown(InputBinding binding) {
    return isDown(Keyboard.none, binding.keys) || isDown(binding.button);
}

/// Returns true if the specified character was pressed this frame.
bool isPressed(char key) {
    return key ? bk.isPressed(key) : false;
}

/// Returns true if one of the specified characters was pressed this frame.
bool isPressed(IStr keys) {
    foreach (key; keys) if (key.isPressed) return true;
    return false;
}

/// Returns true if one of the specified keyboard keys was pressed this frame.
bool isPressed(const(Keyboard) key1, const(Keyboard)[] keys...) {
    if (key1 && bk.isPressed(key1)) return true;
    foreach (key; keys) if (key && bk.isPressed(key)) return true;
    return false;
}

/// Returns true if the specified mouse button was pressed this frame.
bool isPressed(Mouse key) {
    return key ? bk.isPressed(key) : false;
}

/// Returns true if the specified gamepad button was pressed this frame.
bool isPressed(Gamepad key, int id = 0) {
    return key ? bk.isPressed(key, id) : false;
}

/// Returns true if any of the keyboard keys or the gamepad button in the specified binding was pressed this frame.
bool isPressed(InputBinding binding) {
    return isPressed(Keyboard.none, binding.keys) || isPressed(binding.button);
}

/// Returns true if the specified character was released this frame.
bool isReleased(char key) {
    return key ? bk.isReleased(key) : false;
}

/// Returns true if one of the specified characters was released this frame.
bool isReleased(IStr keys) {
    foreach (key; keys) if (key.isReleased) return true;
    return false;
}

/// Returns true if one of the specified keyboard keys was released this frame.
bool isReleased(const(Keyboard) key1, const(Keyboard)[] keys...) {
    if (key1 && bk.isReleased(key1)) return true;
    foreach (key; keys) if (key && bk.isReleased(key)) return true;
    return false;
}

/// Returns true if the specified mouse button was released this frame.
bool isReleased(Mouse key) {
    return key ? bk.isReleased(key) : false;
}

/// Returns true if the specified gamepad button was released this frame.
bool isReleased(Gamepad key, int id = 0) {
    return key ? bk.isReleased(key, id) : false;
}

/// Returns true if any of the keyboard keys or the gamepad button in the specified binding was released this frame.
bool isReleased(InputBinding binding) {
    return isReleased(Keyboard.none, binding.keys) || isReleased(binding.button);
}

/// Returns the direction from the WASD and arrow keys that are currently down. The result is not normalized.
Vec2 wasd() {
    return _engineState.wasdBuffer;
}

/// Returns the direction from the WASD and arrow keys that were pressed this frame. The result is not normalized.
Vec2 wasdPressed() {
    return _engineState.wasdPressedBuffer;
}

/// Returns the direction from the WASD and arrow keys that were released this frame. The result is not normalized.
Vec2 wasdReleased() {
    return _engineState.wasdReleasedBuffer;
}

/// Returns the next recently pressed keyboard key.
/// This acts like a queue. Returns `Keyboard.none` if the queue is empty.
Keyboard dequeuePressedKey() {
    return bk.dequeuePressedKey();
}

/// Returns the next recently pressed character.
/// This acts like a queue. Returns `\0` if the queue is empty.
dchar dequeuePressedRune() {
    return bk.dequeuePressedRune();
}

/// Attaches the given camera and makes it active.
void attach(ref Camera camera, Rounding type = Rounding.none) {
    if (_engineState.userCamera.isAttached) assert(0, "Cannot attach camera because another camera is already attached.");
    bk.beginCamera(camera, resolution, isPixelSnapped ? Rounding.floor : type);
    _engineState.userCamera = camera;
}

// NOTE: The engine viewport should not use this function.
/// Attaches the given viewport and makes it active.
void attach(ViewportId viewport) {
    if (viewport.size.isZero) return;
    if (_engineState.userViewport.isAttached) assert(0, "Cannot attach viewport because another viewport is already attached.");
    if (isResolutionLocked) bk.endViewport(_engineState.viewport.data.data);
    bk.beginViewport(viewport.data);
    bk.clearBackground(viewport.color);
    bk.beginBlend(viewport.blend);
    _engineState.userViewport = viewport;
}

/// Detaches the currently active camera.
void detach(ref Camera camera) {
    if (!camera.isAttached) assert(0, "Cannot detach camera because it is not the attached camera.");
    bk.endCamera(camera);
    _engineState.userCamera = Camera();
}

// NOTE: The engine viewport should not use this function.
/// Detaches the currently active viewport.
void detach(ViewportId viewport) {
    if (viewport.size.isZero) return;
    if (!_engineState.userViewport.isAttached) assert(0, "Cannot detach viewport because it is not the attached viewport.");
    bk.endBlend();
    bk.endViewport(viewport.data);
    _engineState.userViewport = ViewportId();
    if (isResolutionLocked) bk.beginViewport(_engineState.viewport.data.data);
}

/// Begins a clipping region using the given area.
void beginClip(Rect area) {
    if (_engineState.clipIsActive) assert(0, "Cannot begin clip again.");
    bk.beginClip(area);
    _engineState.clipIsActive = true;
}

/// Begins a clipping region using the given area.
void beginClip(float x, float y, float w, float h) {
    beginClip(Rect(x, y, w, h));
}

/// Ends the active clipping region.
void endClip() {
    if (!_engineState.clipIsActive) assert(0, "Cannot end clip again.");
    bk.endClip();
    _engineState.clipIsActive = false;
}

/// Begins a depth sort. Works only with textures.
void beginDepthSort(DepthSortMode mode) {
    if (_engineState.depthSortActive == true) assert(0, "Call `endDepthSort` after `beginDepthSort`.");
    _engineState.depthSortData.commandBuffer.clear();
    _engineState.depthSortData.pairBuffer.clear();
    _engineState.depthSortMode = mode;
    _engineState.depthSortActive = true;
}

/// Ends a depth sort. Works only with textures.
@trusted
void endDepthSort() {
    if (_engineState.depthSortActive == false) assert(0, "Call `beginDepthSort` before `endDepthSort`.");
    _engineState.depthSortActive = false;
    if (_engineState.depthSortData.pairBuffer.length == 0) return;
    with (DepthSortMode) final switch (_engineState.depthSortMode) {
        case topDown:
            stdc.qsort(_engineState.depthSortData.pairBuffer.ptr, _engineState.depthSortData.pairBuffer.length, DepthSortPair.sizeof, &_parinSortTopDown);
            break;
        case layered:
            stdc.qsort(_engineState.depthSortData.pairBuffer.ptr, _engineState.depthSortData.pairBuffer.length, DepthSortPair.sizeof, &_parinSortLayered);
            break;
    }
    foreach (ref temp; _engineState.depthSortData.pairBuffer) {
        auto data = &_engineState.depthSortData.commandBuffer.ptr[temp.i];
        drawTextureArea(
            data.texture,
            data.area,
            data.position,
            data.options,
        );
    }
}

/// Draws a rectangle with the specified area and color.
void drawRect(Rect area, Rgba color = white, float thickness = -1.0f, Vec2 origin = Vec2(), float rotation = 0.0f) {
    bk.drawRect(isPixelSnapped ? area.floor() : area, color, thickness, origin, rotation);
}

/// Draws a rectangle with the specified area and color.
void drawRect(Vec2 position, Vec2 size, Rgba color = white, float thickness = -1.0f, Vec2 origin = Vec2(), float rotation = 0.0f) {
    drawRect(Rect(position, size), color, thickness, origin, rotation);
}

/// Draws a rectangle with the specified area and color.
void drawRect(float x, float y, float w, float h, Rgba color = white, float thickness = -1.0f, Vec2 origin = Vec2(), float rotation = 0.0f) {
    drawRect(Rect(x, y, w, h), color, thickness, origin, rotation);
}

/// Draws a point at the specified location with the given size and color.
void drawVec2(Vec2 point, Rgba color = white, float thickness = 9.0f) {
    drawRect(Rect(point, thickness, thickness).centerArea, color);
}

/// Draws a point at the specified location with the given size and color.
void drawVec2(float x, float y, Rgba color = white, float thickness = 9.0f) {
    drawVec2(Vec2(x, y), color, thickness);
}

/// Draws a circle with the specified area and color.
void drawCirc(Circ area, Rgba color = white, float thickness = -1.0f) {
    bk.drawCirc(isPixelSnapped ? area.floor() : area, color, thickness);
}

/// Draws a circle with the specified area and color.
void drawCirc(Vec2 position, float radius, Rgba color = white, float thickness = -1.0f) {
    drawCirc(Circ(position, radius), color, thickness);
}

/// Draws a circle with the specified area and color.
void drawCirc(float x, float y, float radius, Rgba color = white, float thickness = -1.0f) {
    drawCirc(Circ(x, y, radius), color, thickness);
}

/// Draws a line with the specified area, thickness, and color.
void drawLine(Line area, Rgba color = white, float thickness = 9.0f) {
    bk.drawLine(isPixelSnapped ? area.floor() : area, color, thickness);
}

/// Draws a line with the specified area, thickness, and color.
void drawLine(Vec2 a, Vec2 b, Rgba color = white, float thickness = 9.0f) {
    drawLine(Line(a, b), color, thickness);
}

/// Draws a line with the specified area, thickness, and color.
void drawLine(float x1, float y1, float x2, float y2, Rgba color = white, float thickness = 9.0f) {
    drawLine(Line(x1, y1, x2, y2), color, thickness);
}

/// Draws the surface at the given position with the specified draw options.
/// Note: Surfaces are uploaded to the GPU every time they are drawn.
void drawSurface(ref Surface surface, Vec2 position, DrawOptions options = DrawOptions()) {
    drawSurfaceArea(surface, Rect(surface.size), position, options);
}

/// Draws a portion of the specified surface at the given position with the specified draw options.
/// Note: Surfaces are uploaded to the GPU every time they are drawn.
void drawSurfaceArea(ref Surface surface, Rect area, Vec2 position, DrawOptions options = DrawOptions()) {
    auto target = Rect(position, area.size * options.scale);
    auto origin = options.origin.isZero ? target.origin(options.hook) : options.origin;
    final switch (options.flip) {
        case Flip.none: break;
        case Flip.x: area.size.x *= -1.0f; break;
        case Flip.y: area.size.y *= -1.0f; break;
        case Flip.xy: area.size *= Vec2(-1.0f); break;
    }
    if (isPixelSnapped) {
        bk.drawSurface(
            surface,
            area.floor(),
            target.floor(),
            origin.floor(),
            options.rotation,
            options.color,
        );
    } else {
        bk.drawSurface(
            surface,
            area,
            target,
            origin,
            options.rotation,
            options.color,
        );
    }
}

/// Draws the texture at the given position with the specified draw options.
void drawTexture(TextureId texture, Vec2 position, DrawOptions options = DrawOptions()) {
    drawTextureArea(texture, Rect(texture.size), position, options);
}

/// Draws a portion of the specified texture at the given position with the specified draw options.
void drawTextureArea(TextureId texture, Rect area, Vec2 position, DrawOptions options = DrawOptions()) {
    if (_engineState.depthSortActive) {
        if (_engineState.depthSortData.commandBuffer.push(DepthSortCommand(texture, area, position, options))) {
            endDepthSort();
            beginDepthSort(_engineState.depthSortMode);
            _engineState.depthSortData.commandBuffer.push(DepthSortCommand(texture, area, position, options));
        }
        _engineState.depthSortData.pairBuffer.push(DepthSortPair(position.y, cast(ushort) (_engineState.depthSortData.commandBuffer.length - 1), options.layer));
    } else {
        if (!texture.isValid) {
            if (isInvalidTextureVisible) {
                auto rect = Rect(position, (!area.hasSize ? Vec2(64) : area.size) * options.scale).area(options.hook);
                drawRect(rect, defaultEngineDebugColor1);
                drawRect(rect, defaultEngineDebugColor2, 1);
            }
            return;
        }

        auto target = Rect(position, area.size * options.scale);
        auto origin = options.origin.isZero ? target.origin(options.hook) : options.origin;
        final switch (options.flip) {
            case Flip.none: break;
            case Flip.x: area.size.x *= -1.0f; break;
            case Flip.y: area.size.y *= -1.0f; break;
            case Flip.xy: area.size *= Vec2(-1.0f); break;
        }
        if (isPixelSnapped) {
            bk.drawTexture(
                texture.data,
                area.floor(),
                target.floor(),
                origin.floor(),
                options.rotation,
                options.color,
            );
        } else {
            bk.drawTexture(
                texture.data,
                area,
                target,
                origin,
                options.rotation,
                options.color,
            );
        }
    }
}

/// Draws a 9-slice from the specified texture area at the given target area.
void drawTextureSlice(TextureId texture, Rect area, Rect target, Margin margin, bool canRepeat, DrawOptions options = DrawOptions()) {
    if (!texture.isValid) {
        if (isInvalidTextureVisible) {
            drawRect(target, defaultEngineDebugColor1);
            drawRect(target, defaultEngineDebugColor2, 1);
        }
        return;
    }

    // NOTE: New rule for options. Functions are allowed to ignore values. Should they handle bad values? Ehhh.
    auto tempOptions = options;
    foreach (part; computeSliceParts(area.floor().toIRect(), target.floor().toIRect(), margin)) {
        if (canRepeat && part.canTile) {
            tempOptions.scale = Vec2(1);
            foreach (y; 0 .. part.tileCount.y) { foreach (x; 0 .. part.tileCount.x) {
                auto sourceW = (x != part.tileCount.x - 1) ? part.source.w : max(0, part.target.w - x * part.source.w);
                auto sourceH = (y != part.tileCount.y - 1) ? part.source.h : max(0, part.target.h - y * part.source.h);
                drawTextureArea(
                    texture,
                    Rect(part.source.x, part.source.y, sourceW, sourceH),
                    Vec2(part.target.x + x * part.source.w, part.target.y + y * part.source.h),
                    tempOptions,
                );
            }}
        } else {
            tempOptions.scale = Vec2(
                part.target.w / cast(float) part.source.w,
                part.target.h / cast(float) part.source.h,
            );
            drawTextureArea(
                texture,
                Rect(part.source.x, part.source.y, part.source.w, part.source.h),
                Vec2(part.target.x, part.target.y),
                tempOptions,
            );
        }
    }
}

/// Draws a portion of the specified viewport at the given position with the specified draw options.
void drawViewportArea(ViewportId viewport, Rect area, Vec2 position, DrawOptions options = DrawOptions()) {
    if (!viewport.isValid) {
        if (isInvalidTextureVisible) {
            auto rect = Rect(position, (!area.hasSize ? Vec2(64) : area.size) * options.scale).area(options.hook);
            drawRect(rect, defaultEngineDebugColor1);
            drawRect(rect, defaultEngineDebugColor2, 1);
        }
        return;
    }

    // NOTE: JUST COPY PASTED THE TEXUTYRE CODE, but changed how the flip works.
    auto target = Rect(position, area.size * options.scale);
    auto origin = options.origin.isZero ? target.origin(options.hook) : options.origin;
    final switch (options.flip) {
        case Flip.none: area.size.y *= -1.0f; break;
        case Flip.x: area.size *= Vec2(-1.0f); break;
        case Flip.y: break;
        case Flip.xy: area.size.x *= -1.0f; break;
    }
    if (isPixelSnapped) {
        bk.drawViewport(
            viewport.data,
            area.floor(),
            target.floor(),
            origin.floor(),
            options.rotation,
            options.color,
        );
    } else {
        bk.drawViewport(
            viewport.data,
            area,
            target,
            origin,
            options.rotation,
            options.color,
        );
    }
}

/// Draws the viewport at the given position with the specified draw options.
void drawViewport(ViewportId viewport, Vec2 position, DrawOptions options = DrawOptions()) {
    drawViewportArea(viewport, Rect(viewport.size), position, options);
}

/// Draws a single character from the specified font at the given position with the specified draw options.
Vec2 drawRune(FontId font, dchar rune, Vec2 position, DrawOptions options = DrawOptions()) {
    if (!font.isValid) {
        if (isInvalidFontVisible) font = engineFont;
        else return Vec2();
    }

    auto rect = font.glyphInfo(rune).rect.toRect();
    auto origin = options.origin.isZero ? rect.origin(options.hook) : options.origin;
    bk.pushMatrix();
    if (isPixelSnapped) {
        bk.matrixTranslate(floor(position.x), floor(position.y), 0.0f);
    } else {
        bk.matrixTranslate(position.x, position.y, 0.0f);
    }
    bk.matrixRotate(options.rotation, 0.0f, 0.0f, 1.0f);
    bk.matrixScale(options.scale.x, options.scale.y, 1.0f);
    bk.matrixTranslate(floor(-origin.x), floor(-origin.y), 0.0f);
    bk.drawRune(font.data, rune, Vec2(), options.color);
    bk.popMatrix();
    return rect.size;
}

/// Draws a single character from the default font at the given position with the specified draw options.
/// Call `setDefaultFont` before using this function.
Vec2 drawRune(dchar rune, Vec2 position, DrawOptions options = DrawOptions()) {
    return drawRune(_engineState.defaultFont, rune, position, options);
}

/// Draws text with the given font at the given position using the provided draw options.
@trusted
Vec2 drawText(FontId font, IStr text, Vec2 position, DrawOptions options = DrawOptions(), TextOptions extra = TextOptions()) {
    if (!font.isValid) {
        if (isInvalidFontVisible) font = engineFont;
        else return Vec2();
    }

    auto drawSize = measureTextSize(font, text, DrawOptions(Vec2(1.0f)), extra);
    auto origin = Rect(drawSize).origin(options.hook);

    bk.pushMatrix();
    if (isPixelSnapped) bk.matrixTranslate(floor(position.x), floor(position.y), 0.0f);
    else bk.matrixTranslate(position.x, position.y, 0.0f);
    bk.matrixRotate(options.rotation, 0.0f, 0.0f, 1.0f);
    bk.matrixScale(options.scale.x, options.scale.y, 1.0f);
    bk.matrixTranslate(floor(-origin.x), floor(-origin.y), 0.0f);

    auto textColor = options.color;
    auto shake = false;
    auto wave = false;
    auto rainbow = false;
    auto totalVisibleCodepoints = cast(Sz) 0;
    Sz i = 0;
    while (i < text.length) {
        if (_parseTextCode(text, i, textColor, shake, wave, rainbow, options.color)) continue;
        auto cp = decodeCodepoint(text, i);
        if (cp.value != '\n') totalVisibleCodepoints += 1;
        i += cp.size;
    }
    auto maxVisibleCodepointCount = extra.visibilityCount ? cast(Sz) extra.visibilityCount : cast(Sz) (totalVisibleCodepoints * extra.visibilityRatio);

    textColor = options.color;
    shake = false;
    wave = false;
    rainbow = false;
    auto visibleCodepointCount = cast(Sz) 0;
    auto lineStart = cast(Sz) 0;
    auto textOffsetY = 0.0f;

    nothrow @nogc void drawLine(IStr line) {
        auto lineWidth = 0;
        auto lineColor = textColor;
        auto lineShake = shake;
        auto lineWave = wave;
        auto lineRainbow = rainbow;
        Sz lineIndex = 0;
        while (lineIndex < line.length) {
            if (_parseTextCode(line, lineIndex, lineColor, lineShake, lineWave, lineRainbow, options.color)) continue;
            auto cp = decodeCodepoint(line, lineIndex);
            auto glyphInfo = font.glyphInfo(cp.value);
            lineWidth += glyphInfo.advanceX ? glyphInfo.advanceX + font.runeSpacing : glyphInfo.rect.w + glyphInfo.offset.x + font.runeSpacing;
            lineIndex += cp.size;
        }

        auto textOffsetX = 0.0f;
        auto alignmentWidth = cast(float) (extra.alignmentWidth > drawSize.x ? extra.alignmentWidth : cast(int) drawSize.x);
        final switch (extra.alignment) {
            case Alignment.left: break;
            case Alignment.center: textOffsetX = alignmentWidth * 0.5f - lineWidth * 0.5f; break;
            case Alignment.right: textOffsetX = alignmentWidth - lineWidth; break;
        }

        if (extra.isRightToLeft) {
            textOffsetX += lineWidth;
            Sz j = line.length;
            while (j > 0) {
                if (visibleCodepointCount >= maxVisibleCodepointCount) break;
                auto cp = decodeCodepointBefore(line, j);
                auto glyphInfo = font.glyphInfo(cp.value);
                auto advance = glyphInfo.advanceX ? glyphInfo.advanceX + font.runeSpacing : glyphInfo.rect.w + glyphInfo.offset.x + font.runeSpacing;
                textOffsetX -= advance;
                auto drawColor = rainbow ? Rgba(
                    cast(ubyte) (128 + 127 * sin((elapsedTickTime * 260.0 + visibleCodepointCount * 34.0) * 0.0174532925f)),
                    cast(ubyte) (128 + 127 * sin((elapsedTickTime * 260.0 + visibleCodepointCount * 34.0 + 120.0f) * 0.0174532925f)),
                    cast(ubyte) (128 + 127 * sin((elapsedTickTime * 260.0 + visibleCodepointCount * 34.0 + 240.0f) * 0.0174532925f)),
                    255,
                ) : textColor;
                auto drawOffset = Vec2();
                auto t = cast(float) elapsedTickTime;
                if (shake) {
                    drawOffset.x += sin(t * 28.0f + visibleCodepointCount * 7.0f) * 1.0f * _engineState.textCodeShakeStrength;
                    drawOffset.y += cos(t * 24.0f + visibleCodepointCount * 9.0f) * 1.0f * _engineState.textCodeShakeStrength;
                }
                if (wave) drawOffset.y += sin(t * 8.0f + visibleCodepointCount * 0.7f) * 2.0f * _engineState.textCodeWaveStrength;
                if (cp.value != ' ' && cp.value != '\t') bk.drawRune(font.data, cp.value, Vec2(textOffsetX, textOffsetY) + drawOffset, drawColor);
                visibleCodepointCount += 1;
                j -= cp.size;
            }
        } else {
            lineIndex = 0;
            while (lineIndex < line.length) {
                if (_parseTextCode(line, lineIndex, textColor, shake, wave, rainbow, options.color)) continue;
                auto cp = decodeCodepoint(line, lineIndex);
                if (visibleCodepointCount < maxVisibleCodepointCount) {
                    auto glyphInfo = font.glyphInfo(cp.value);
                    auto drawColor = rainbow ? Rgba(
                        cast(ubyte) (128 + 127 * sin((elapsedTickTime * 260.0 + visibleCodepointCount * 34.0) * 0.0174532925f)),
                        cast(ubyte) (128 + 127 * sin((elapsedTickTime * 260.0 + visibleCodepointCount * 34.0 + 120.0f) * 0.0174532925f)),
                        cast(ubyte) (128 + 127 * sin((elapsedTickTime * 260.0 + visibleCodepointCount * 34.0 + 240.0f) * 0.0174532925f)),
                        255,
                    ) : textColor;
                    auto drawOffset = Vec2();
                    auto t = cast(float) elapsedTickTime;
                    if (shake) {
                        drawOffset.x += sin(t * 28.0f + visibleCodepointCount * 7.0f) * 1.0f * _engineState.textCodeShakeStrength;
                        drawOffset.y += cos(t * 24.0f + visibleCodepointCount * 9.0f) * 1.0f * _engineState.textCodeShakeStrength;
                    }
                    if (wave) drawOffset.y += sin(t * 8.0f + visibleCodepointCount * 0.7f) * 2.0f * _engineState.textCodeWaveStrength;
                    if (cp.value != ' ' && cp.value != '\t') bk.drawRune(font.data, cp.value, Vec2(textOffsetX, textOffsetY) + drawOffset, drawColor);
                    textOffsetX += glyphInfo.advanceX ? glyphInfo.advanceX + font.runeSpacing : glyphInfo.rect.w + glyphInfo.offset.x + font.runeSpacing;
                    visibleCodepointCount += 1;
                }
                lineIndex += cp.size;
            }
        }
        textOffsetY += font.lineSpacing;
    }

    Sz textIndex = 0;
    while (textIndex < text.length) {
        auto cp = decodeCodepoint(text, textIndex);
        if (cp.value == '\n') {
            drawLine(text[lineStart .. textIndex]);
            lineStart = textIndex + cp.size;
        }
        textIndex += cp.size;
    }
    drawLine(text[lineStart .. $]);

    bk.popMatrix();
    return Vec2(drawSize.x * options.scale.x, drawSize.y * options.scale.y).floor();
}

/// Draws text with the default font at the given position with the provided draw options.
/// Call `setDefaultFont` before using this function.
Vec2 drawText(IStr text, Vec2 position, DrawOptions options = DrawOptions(), TextOptions extra = TextOptions()) {
    return drawText(_engineState.defaultFont, text, position, options, extra);
}

/// Draws debug engine information at the given position with the provided draw options.
/// Hold the left mouse button to create and resize a debug area.
/// Hold the right mouse button to move the debug area.
/// Press the middle mouse button to clear the debug area.
void drawDebugEngineInfo(Vec2 canvasPoint, ref Camera camera, DrawOptions options = DrawOptions(), bool isLogging = false) {
    static clickPoint = Vec2();
    static clickOffset = Vec2();
    static a = Vec2();
    static b = Vec2();
    static s = Vec2();

    IStr text;
    auto mouse = mouse.toScenePoint(camera);
    if (Mouse.middle.isPressed) s = Vec2();
    if (Mouse.right.isDown) {
        if (s.isZero) {
            if (Mouse.right.isPressed) clickPoint = mouse;
            a = Vec2(min(clickPoint.x, mouse.x), min(clickPoint.y, mouse.y));
            b = a;
        } else {
            if (Mouse.right.isPressed) clickOffset = a - mouse;
            a = mouse + clickOffset;
        }
    }
    if (Mouse.left.isDown) {
        if (Mouse.left.isPressed) clickPoint = mouse;
        a = Vec2(min(clickPoint.x, mouse.x), min(clickPoint.y, mouse.y));
        b = Vec2(max(clickPoint.x, mouse.x), max(clickPoint.y, mouse.y));
        s = b - a;
        text = "FPS: {}\nAssets: (T{} F{} S{})\nMouse: A({} {}) B({} {}) S({} {})".fmt(
            fps,
            textureIdCount,
            fontIdCount,
            soundIdCount,
            cast(int) a.x,
            cast(int) a.y,
            cast(int) b.x,
            cast(int) b.y,
            cast(int) s.x,
            cast(int) s.y,
        );
    } else {
        if (s.isZero) {
            text = "FPS: {}\nAssets: (T{} F{} S{})\nMouse: ({} {})".fmt(
                fps,
                textureIdCount,
                fontIdCount,
                soundIdCount,
                cast(int) mouse.x,
                cast(int) mouse.y,
            );
        } else {
            text = "FPS: {}\nAssets: (T{} F{} S{})\nMouse: ({} {})\nArea: A({} {}) B({} {}) S({} {})".fmt(
                fps,
                textureIdCount,
                fontIdCount,
                soundIdCount,
                cast(int) mouse.x,
                cast(int) mouse.y,
                cast(int) a.x,
                cast(int) a.y,
                cast(int) b.x,
                cast(int) b.y,
                cast(int) s.x,
                cast(int) s.y,
            );
        }
    }
    drawRect(Rect(a.toCanvasPoint(camera), s), defaultEngineDebugColor1);
    drawRect(Rect(a.toCanvasPoint(camera), s), defaultEngineDebugColor2, 1);
    drawText(text, canvasPoint, options);
    if (isLogging && (Mouse.left.isReleased || Mouse.right.isReleased)) {
        printf(
            "Debug Engine Info\n A: Vec2({}, {})\n B: Vec2({}, {})\n S: Vec2({}, {}){}",
            cast(int) a.x,
            cast(int) a.y,
            cast(int) b.x,
            cast(int) b.y,
            cast(int) s.x,
            cast(int) s.y,
            eol,
        );
    }
}

/// Draws debug engine information at the given position with the provided draw options.
/// Hold the left mouse button to create and resize a debug area.
/// Hold the right mouse button to move the debug area.
/// Press the middle mouse button to clear the debug area.
void drawDebugEngineInfo(Vec2 canvasPoint, DrawOptions options = DrawOptions(), bool isLogging = false) {
    auto camera = Camera();
    drawDebugEngineInfo(canvasPoint, camera, options, isLogging);
}

/// Plays the given sound. If the sound is already playing, this has no effect.
void playSound(SoundId sound) {
    bk.playSound(sound.data);
}

/// Plays the given sound without cutting off the previous play.
/// The sound has to be fully loaded into memory (see `loadSound`).
void playSoundOverlapped(SoundId sound) {
    bk.playSoundOverlapped(sound.data);
}

/// Stops playback of the given sound.
void stopSound(SoundId sound) {
    bk.stopSound(sound.data);
}

/// Starts playback of the given sound from the beginning.
void startSound(SoundId sound) {
    bk.startSound(sound.data);
}

/// Pauses playback of the given sound.
void pauseSound(SoundId sound) {
    bk.pauseSound(sound.data);
}

/// Resumes playback of the given sound if it was paused.
void resumeSound(SoundId sound) {
    bk.resumeSound(sound.data);
}

/// Moves the sound to the given time in seconds. Does not work with fully loaded sounds.
void seekSound(SoundId sound, float seconds) {
    bk.seekSound(sound.data, seconds);
}

/// Changes the volume of the given sound over time.
void fadeSoundVolume(SoundId sound, float target, float seconds) {
    bk.fadeSoundVolume(sound.data, target, seconds);
}

/// Fades out and stops the given sound. The volume is restored after that.
void fadeSoundOut(SoundId sound, float seconds) {
    bk.fadeSoundOut(sound.data, seconds);
}

/// Toggles whether the sound is playing or stopped.
void toggleSoundIsActive(SoundId sound) {
    if (sound.isActive) stopSound(sound);
    else playSound(sound);
}

/// Toggles whether the sound is paused or resumed.
void toggleSoundIsPaused(SoundId sound) {
    if (sound.isPaused) resumeSound(sound);
    else pauseSound(sound);
}

/// Returns the current master volume level.
float masterVolume() {
    return bk.masterVolume;
}

/// Sets the master volume level.
void setMasterVolume(float value) {
    bk.setMasterVolume(value);
}

// --- World Drawing

/// Draws a tile with a texture.
void drawTile(TextureId texture, Tile tile, DrawOptions options = DrawOptions()) {
    auto tempOptions = options;
    tempOptions.flip = tile.flip;

    if (!texture.isValid) {
        if (isInvalidTextureVisible) {
            auto rect = tile.area;
            drawRect(rect, defaultEngineDebugColor1);
            drawRect(rect, defaultEngineDebugColor2, 1);
        }
        return;
    }

    if (!tile.hasSize || !tile.hasId) return;
    auto textureColCount = texture.width / tile.width;
    if (textureColCount <= 0) return;
    drawTextureArea(texture, tile.textureArea(textureColCount), tile.position, tempOptions);
}

/// Draws a tile map with a texture. The view area controls what is visible.
void drawTileMap(Sz N)(TextureId texture, ref GTileMap!N map, Rect viewArea = Rect(), DrawOptions options = DrawOptions()) {
    if (!texture.isValid) {
        if (isInvalidTextureVisible) {
            auto rect = Rect(map.position, map.size);
            drawRect(rect, defaultEngineDebugColor1);
            drawRect(rect, defaultEngineDebugColor2, 1);
        }
        return;
    }

    if (!map.hasSize) return;
    auto hasAreaSize = viewArea.hasSize;
    auto topLeftPoint = viewArea.topLeftPoint;
    auto bottomRightPoint = viewArea.bottomRightPoint;
    auto textureColCount = texture.width / map.tileWidth;
    if (textureColCount <= 0) return;
    auto textureArea = Rect(map.tileWidth, map.tileHeight);
    auto colRow1 = !hasAreaSize ? IVec2() : IVec2(
        cast(int) clamp((topLeftPoint.x - map.position.x) / map.tileWidth, 0, map.colCount - 1),
        cast(int) clamp((topLeftPoint.y - map.position.y) / map.tileHeight, 0, map.rowCount - 1),
    );
    auto colRow2 = !hasAreaSize ? IVec2(cast(int) map.colCount - 1, cast(int) map.rowCount - 1) : IVec2(
        cast(int) clamp((bottomRightPoint.x - map.position.x) / map.tileWidth + map.extraTileCount, 0, map.colCount - 1),
        cast(int) clamp((bottomRightPoint.y - map.position.y) / map.tileHeight + map.extraTileCount, 0, map.rowCount - 1),
    );
    foreach (ref layer; map.layers) {
        foreach (row; colRow1.y .. colRow2.y + 1) {
            foreach (col; colRow1.x .. colRow2.x + 1) {
                auto id = layer[row, col];
                if (id == defaultEmptyTileId) continue;
                textureArea.position.x = (id % textureColCount) * map.tileWidth;
                textureArea.position.y = (id / textureColCount) * map.tileHeight;
                drawTextureArea(
                    texture,
                    textureArea,
                    map.position + Vec2(col * map.tileWidth, row * map.tileHeight),
                    options,
                );
            }
        }
    }
}

/// Draws a tile map with a texture. The camera controls what is visible.
void drawTileMap(Sz N)(TextureId texture, ref GTileMap!N map, ref Camera camera, DrawOptions options = DrawOptions()) {
    drawTileMap(texture, map, camera.area(resolution), options);
}

/// Draws a sprite with a texture. The Hook and Flip of the options is ignored.
void drawSprite(TextureId texture, Sprite sprite, DrawOptions options = DrawOptions()) {
    auto tempOptions = options;
    tempOptions.hook = sprite.hook;
    tempOptions.flip = sprite.flip;

    if (!texture.isValid) {
        if (isInvalidTextureVisible) {
            auto rect = Rect(sprite.position, sprite.size * tempOptions.scale).area(tempOptions.hook);
            drawRect(rect, defaultEngineDebugColor1);
            drawRect(rect, defaultEngineDebugColor2, 1);
        }
        return;
    }

    if (!sprite.hasSize) return;
    auto top = sprite.atlasTop + sprite.animation.frameRow * sprite.height;
    auto gridWidth = (texture.width - sprite.atlasLeft) / sprite.width;
    if (gridWidth == 0) return;

    auto row = sprite.frame / gridWidth;
    auto col = sprite.frame % gridWidth;
    auto area = Rect(sprite.atlasLeft + col * sprite.width, top + row * sprite.height, sprite.width, sprite.height);
    drawTextureArea(texture, area, sprite.position, tempOptions);
}

/// Draws a sprite stack later.
void drawSpriteStackLayer(TextureId texture, SpriteStack stack, uint layer, Rgba layerColor = white, float layerScale = 1.0f) {
    auto options = DrawOptions(layerColor, Hook.center);
    options.rotation = stack.rotation;
    options.scale = Vec2(layerScale);
    auto atlasBottom = stack.atlasTop + stack.layerCount * stack.height;
    auto stackTargetPosition = stack.position + Vec2(0.0f, layer * -options.scale.y);
    with (SpriteStackDrawMode) final switch (stack.drawMode) {
        case pixelRowLayers:
            auto pixelRowArea = Rect(stack.atlasLeft, stack.atlasTop + stack.height - layer - 1, stack.width, 1);
            drawTextureArea(texture, pixelRowArea, stackTargetPosition, options);
            break;
        case goxelLayers:
            auto goxelArea = Rect(stack.atlasLeft + layer * stack.width, stack.atlasTop, stack.width, stack.height);
            drawTextureArea(texture, goxelArea, stackTargetPosition, options);
            break;
        case magicaVoxelLayers:
            auto magicaVoxelArea = Rect(stack.atlasLeft, atlasBottom - stack.height * (layer + 1), stack.width, stack.height);
            drawTextureArea(texture, magicaVoxelArea, stackTargetPosition, options);
            break;
    }
}

/// Draws a sprite stack as is, without any depth.
void drawSpriteStack(TextureId texture, SpriteStack stack, Rgba layerColor = white, float layerScale = 1.0f) {
    foreach (layer; 0 .. stack.layerCount) drawSpriteStackLayer(texture, stack, layer, layerColor, layerScale);
}

/// Draws debug rectangles based on the given box world.
void drawDebugBoxWorld(ref BoxWorld world, Rgba actorColor = blue, Rgba wallColor = maroon, Rgba oneWayWallColor = orange) {
    foreach (ref wall; world.walls) drawRect(wall.area.toRect(), (wall.properties.side ? oneWayWallColor : wallColor).alpha(defaultEngineDebugColor1.a));
    foreach (ref actor; world.actors) drawRect(actor.area.toRect(), actorColor.alpha(defaultEngineDebugColor1.a));
}

// --- UI Helpers

/// Initializes the microui context and sets temporary text size functions. Value `font` should be a `FontId*`.
@trusted
void readyUi(ref UiContext ui, UiCommand[] commandsBuffer, char[] charDataBuffer, UiFont font = null, uint fontScale = 1, UiIconIdSizeFunc iconSizeFunc = null) {
    auto data = font ? cast(FontId*) font : &_engineState.defaultFont;
    ui.ready(&_parinTempUiTextSizeFunc, commandsBuffer, charDataBuffer, data, fontScale, iconSizeFunc);
    ui.manualBordersMode = true;
    if (data) {
        auto size = data.size * ui.style.fontScale;
        auto t = (size - 16.0f) / (38.0f - 16.0f);
        if (t > 0.0f) {
            // Scale factor: 0.0 at size=16, 1.0 at size=38.
            ui.style.border = cast(int) lerp(1, 3, t);
            ui.style.padding += cast(int) lerp(0, 8, t);
        }
    }
}

/// Handles input events and updates the microui context accordingly.
void handleUiInput(ref UiContext ui) {
    ui.input.mousePosition = mouse.toIVec();
    ui.input.mouseButtonDown |= Mouse.left.isDown ? UiMouseButtonFlag.left : 0;
    ui.input.mouseButtonPressed |= Mouse.left.isPressed ? UiMouseButtonFlag.left : 0;
    ui.input.mouseButtonReleased |= Mouse.left.isReleased ? UiMouseButtonFlag.left : 0;
    ui.input.mouseButtonDown |= Mouse.right.isDown ? UiMouseButtonFlag.right : 0;
    ui.input.mouseButtonPressed |= Mouse.right.isPressed ? UiMouseButtonFlag.right : 0;
    ui.input.mouseButtonReleased |= Mouse.right.isReleased ? UiMouseButtonFlag.right : 0;
    ui.input.mouseButtonDown |= Mouse.middle.isDown ? UiMouseButtonFlag.middle : 0;
    ui.input.mouseButtonPressed |= Mouse.middle.isPressed ? UiMouseButtonFlag.middle : 0;
    ui.input.mouseButtonReleased |= Mouse.middle.isReleased ? UiMouseButtonFlag.middle : 0;

    ui.input.keyDown |= Keyboard.left.isDown ? UiKeyFlag.left : 0;
    ui.input.keyPressed |= Keyboard.left.isPressed ? UiKeyFlag.left : 0;
    ui.input.keyReleased |= Keyboard.left.isReleased ? UiKeyFlag.left : 0;

    ui.input.keyDown |= Keyboard.right.isDown ? UiKeyFlag.right : 0;
    ui.input.keyPressed |= Keyboard.right.isPressed ? UiKeyFlag.right : 0;
    ui.input.keyReleased |= Keyboard.right.isReleased ? UiKeyFlag.right : 0;

    ui.input.keyDown |= Keyboard.up.isDown ? UiKeyFlag.up : 0;
    ui.input.keyPressed |= Keyboard.up.isPressed ? UiKeyFlag.up : 0;
    ui.input.keyReleased |= Keyboard.up.isReleased ? UiKeyFlag.up : 0;

    ui.input.keyDown |= Keyboard.down.isDown ? UiKeyFlag.down : 0;
    ui.input.keyPressed |= Keyboard.down.isPressed ? UiKeyFlag.down : 0;
    ui.input.keyReleased |= Keyboard.down.isReleased ? UiKeyFlag.down : 0;

    ui.input.keyDown |= Keyboard.tab.isDown ? UiKeyFlag.tab : 0;
    ui.input.keyPressed |= Keyboard.tab.isPressed ? UiKeyFlag.tab : 0;
    ui.input.keyReleased |= Keyboard.tab.isReleased ? UiKeyFlag.tab : 0;

    ui.input.keyDown |= Keyboard.enter.isDown ? UiKeyFlag.enter : 0;
    ui.input.keyPressed |= Keyboard.enter.isPressed ? UiKeyFlag.enter : 0;
    ui.input.keyReleased |= Keyboard.enter.isReleased ? UiKeyFlag.enter : 0;

    ui.input.keyDown |= Keyboard.esc.isDown ? UiKeyFlag.esc : 0;
    ui.input.keyPressed |= Keyboard.esc.isPressed ? UiKeyFlag.esc : 0;
    ui.input.keyReleased |= Keyboard.esc.isReleased ? UiKeyFlag.esc : 0;

    ui.input.keyDown |= Keyboard.shift.isDown ? UiKeyFlag.shift : 0;
    ui.input.keyPressed |= Keyboard.shift.isPressed ? UiKeyFlag.shift : 0;
    ui.input.keyReleased |= Keyboard.shift.isReleased ? UiKeyFlag.shift : 0;
}

/// Draws the microui context to the screen.
@trusted
void drawUiState(ref UiContext ui) {
    auto styleFont = cast(FontId*) ui.style.font;
    auto styleTexture = cast(TextureId*) ui.style.texture;
    auto parinOptions = DrawOptions(); // NOTE: Can be weird, but works if you are not a noob.

    foreach (ref command; ui.commands) {
        auto color = ui.style.colors[command.base.colorType];
        parinOptions.color = color;
        parinOptions.scale = Vec2(1);
        with (UiCommandType) final switch (command.type) {
            case none:
                break;
            case rect:
                if (ui.manualBordersMode) {
                    auto borderColor = ui.style.colors[(command.rect.flags & UiCommandFlag.off) ? UiColorType.borderOff : UiColorType.border];
                    auto borderRect = command.rect.data;
                    borderRect.addAll(ui.style.border);
                    drawRect(borderRect.toRect(), borderColor);
                    drawRect(command.rect.toRect(), color);
                } else {
                    drawRect(command.rect.toRect(), color);
                }
                break;
            case text:
                parinOptions.scale = Vec2(ui.style.fontScale);
                drawText(*styleFont, command.text, command.text.area.position.toVec(), parinOptions);
                break;
            case icon:
                break; // TODO: Probably needs a function pointer??
        }
    }
}

/// Begins input handling and UI processing.
void beginUiFrame(ref UiContext ui) {
    ui.handleUiInput();
    ui.begin();
}

/// Ends UI processing and performs drawing.
void endUiFrame(ref UiContext ui) {
    ui.end();
    ui.drawUiState();
}

/// This mixin sets up a main function that opens and updates the window using the `ready`, `update`, and `finish` functions.
mixin template runGame(
    alias readyFunc,
    alias updateFunc,
    alias finishFunc,
    int width = defaultEngineWidth,
    int height = defaultEngineHeight,
    IStr title = defaultEngineTitle,
    bool vsyncOff = false,
) {
    int _parinMain() {
        import _parinModule = parin.engine;

        UpdateFunc targetUpdateFunc;
        static if (__traits(isStaticFunction, updateFunc)) targetUpdateFunc = &updateFunc;
        CallFunc targetReadyFunc;
        static if (__traits(isStaticFunction, readyFunc)) targetReadyFunc = &readyFunc;
        CallFunc targetFinishFunc;
        static if (__traits(isStaticFunction, finishFunc)) targetFinishFunc = &finishFunc;

        _parinModule.updateWindow(targetUpdateFunc, targetReadyFunc, targetFinishFunc);
        return 0;
    }

    version (D_BetterC) {
        version (Emscripten) {
            extern(C) int main(int argc, const(char)** argv) {
                import _parinModule = parin.engine;

                _parinModule.openWindowC(width, height, argc, argv, title, vsyncOff);
                return _parinMain();
            }
        } else version (WASI) {
            extern(C) void main() {
                import _parinModule = parin.engine;

                _parinModule.openWindowC(width, height, 0, null, title, vsyncOff);
                _parinMain();
            }
        } else {
            extern(C) int main(int argc, const(char)** argv) {
                import _parinModule = parin.engine;

                _parinModule.openWindowC(width, height, argc, argv, title, vsyncOff);
                return _parinMain();
            }
        }
    } else {
        int main(immutable(char)[][] args) {
            import _parinModule = parin.engine;

            _parinModule.openWindow(width, height, args, title, vsyncOff);
            return _parinMain();
        }
    }
}

/// This mixin sets up a main function that opens and updates the window using the `update` function.
mixin template runDemo(
    alias updateFunc,
    IStr title = defaultEngineTitle,
    bool vsyncOff = false,
) {
    mixin runGame!(
        null,
        updateFunc,
        null,
        defaultEngineWidth,
        defaultEngineHeight,
        title,
        vsyncOff
    );
}
