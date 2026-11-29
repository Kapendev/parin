/// This example shows how to use text codes for color and simple effects.
/// Codes start with `\^` (normal strings use `\\^`):
/// - `\^cX`          : set color to palette index `X` (`0-9`, `a-f`, `A-F`)
/// - `\^r`           : reset color and effects
/// - `\^s1` or `\^s0`: enable / disable shake
/// - `\^w1` or `\^w0`: enable / disable wave
/// - `\^n1` or `\^n0`: enable / disable rainbow

import parin;

auto useCustomPalette = false;

immutable HexPalette!16 customHexPalette = [
    0xF6E7CB, 0xD4A373, 0xBC6C25, 0x7F5539,
    0x5E503F, 0xA3B18A, 0x588157, 0x344E41,
    0xCAD2C5, 0x84A59D, 0x006D77, 0x83C5BE,
    0xE29578, 0xFFDDD2, 0xB5838D, 0x6D6875,
];

void ready() {
    lockResolution(480, 270);
}

bool update(float dt) {
    // Each effect on its own line.
    drawText(`Color:   \^c8red\^r \^c9orange\^r \^cbblue\^r \^cepink\^r`, Vec2(8, 8));
    drawText(`Shake:   \^s1this text shakes\^s0`, Vec2(8, 24));
    drawText(`Wave:    \^w1this text waves\^w0`, Vec2(8, 40));
    drawText(`Rainbow: \^n1this text is rainbow\^n0`, Vec2(8, 56));

    // Effects can be combined.
    drawText(`Combo:   \^c8\^s1red shake\^r  \^cc\^w1blue wave\^r  \^cb\^n1rainbow\^r`, Vec2(8, 80));

    // Other useful things.
    drawText("\\^c7Multi-line:\n\\^c8line 1\n\\^cc\\^w1line 2 wave\\^r\n\\^cb\\^n1line 3 rainbow\\^r", Vec2(8, 104));

    auto visible = cast(ushort) (fmod(elapsedTickTime * 10.0f, 36.0f));
    auto typeExtra = TextOptions();
    typeExtra.visibilityCount = visible;
    drawText(`Typewriter: \^c8Hello \^cbworld\^r!`, Vec2(8, 156), DrawOptions(), typeExtra);
    drawText("Normal strings: \"\\^c8red\\^r\" lets you use \\n", Vec2(8, 172));

    if (Keyboard.space.isPressed) {
        useCustomPalette = !useCustomPalette;
        if (useCustomPalette) setTextCodePalette(customHexPalette);
        else setTextCodePalette(defaultTextCodePalette);
    }

    drawText(fmt("SPACE: toggle palette ({})", useCustomPalette ? "custom" : "default"), Vec2(8, 236));
    drawText(`Palette: \^c0 0 \^c1 1 \^c2 2 \^c3 3 \^c4 4 \^c5 5 \^c6 6 \^c7 7 \^c8 8 \^c9 9 \^ca a \^cb b \^cc c \^cd d \^ce e \^cf f \^r`, Vec2(8, 250));
    return false;
}

mixin runGame!(ready, update, null);
