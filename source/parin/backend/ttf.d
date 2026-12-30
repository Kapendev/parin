// ---
// Copyright 2026 Alexandros F. G. Kapretsos
// SPDX-License-Identifier: MIT
// Email: alexandroskapretsos@gmail.com
// Project: https://github.com/Kapendev/parin
// ---

// Ported from `stb_truetype` (public domain, https://github.com/nothings/stb). Only TrueType outlines are supported.

module parin.backend.ttf;

import parin.joka.math;
import parin.joka.memory;
import parin.joka.types;

struct TtfFont {
    const(ubyte)[] data;
    uint loca;
    uint glyf;
    uint hhea;
    uint hmtx;
    uint indexMap;
    int glyphCount;
    int locaFormat;
}

struct _TtfTransform {
    float a = 1.0f;
    float b = 0.0f;
    float c = 0.0f;
    float d = 1.0f;
    float x = 0.0f;
    float y = 0.0f;

    // @--
    @safe nothrow @nogc:

    Vec2 apply(float px, float py) {
        return Vec2(a * px + c * py + x, b * px + d * py + y);
    }
}

struct _TtfCanvas {
    float[] cells;
    int width;
    int height;
}

__gshared List!float _ttfCells;

// @--
@trusted nothrow @nogc:

void ttfFreeBuffers() {
    _ttfCells.free();
}

// NOTE: Reads outside the data return zero, so broken fonts can't read other memory.
uint _ttfU8(ref TtfFont font, Sz i) {
    return i < font.data.length ? font.data[i] : 0;
}

uint _ttfU16(ref TtfFont font, Sz i) {
    return (_ttfU8(font, i) << 8) | _ttfU8(font, i + 1);
}

int _ttfS16(ref TtfFont font, Sz i) {
    return cast(short) _ttfU16(font, i);
}

uint _ttfU32(ref TtfFont font, Sz i) {
    return (_ttfU16(font, i) << 16) | _ttfU16(font, i + 2);
}

uint _ttfFindTable(ref TtfFont font, IStr tag) {
    foreach (i; 0 .. _ttfU16(font, 4)) {
        auto entry = 12 + 16 * i;
        if (entry + 16 > font.data.length) break;
        if (cast(const(char)[]) font.data[entry .. entry + 4] == tag) return _ttfU32(font, entry + 8);
    }
    return 0;
}

bool ttfInit(ref TtfFont font, const(ubyte)[] data) {
    font = TtfFont(data);
    auto cmap = _ttfFindTable(font, "cmap");
    auto head = _ttfFindTable(font, "head");
    font.loca = _ttfFindTable(font, "loca");
    font.glyf = _ttfFindTable(font, "glyf");
    font.hhea = _ttfFindTable(font, "hhea");
    font.hmtx = _ttfFindTable(font, "hmtx");
    if (!cmap || !head || !font.loca || !font.glyf || !font.hhea || !font.hmtx) return false;
    auto maxp = _ttfFindTable(font, "maxp");
    font.glyphCount = maxp ? _ttfU16(font, maxp + 4) : 0xFFFF;
    font.locaFormat = _ttfU16(font, head + 50);
    foreach (i; 0 .. _ttfU16(font, cmap + 2)) {
        auto record = cmap + 4 + 8 * i;
        auto platform = _ttfU16(font, record);
        auto encoding = _ttfU16(font, record + 2);
        auto isUnicode = platform == 0 || (platform == 3 && (encoding == 1 || encoding == 10));
        if (isUnicode || (platform == 3 && encoding == 0 && !font.indexMap)) font.indexMap = cmap + _ttfU32(font, record + 4);
    }
    return font.indexMap != 0;
}

int ttfGlyphIndex(ref TtfFont font, uint codepoint) {
    auto map = font.indexMap;
    switch (_ttfU16(font, map)) {
        case 0:
            return codepoint < _ttfU16(font, map + 2) - 6 ? _ttfU8(font, map + 6 + codepoint) : 0;
        case 4:
            if (codepoint > 0xFFFF) return 0;
            auto segmentCount = _ttfU16(font, map + 6) / 2;
            foreach (i; 0 .. segmentCount) {
                if (codepoint > _ttfU16(font, map + 14 + 2 * i)) continue;
                auto start = _ttfU16(font, map + 16 + segmentCount * 2 + 2 * i);
                if (codepoint < start) return 0;
                auto delta = _ttfS16(font, map + 16 + segmentCount * 4 + 2 * i);
                auto rangeAddress = map + 16 + segmentCount * 6 + 2 * i;
                auto range = _ttfU16(font, rangeAddress);
                if (range == 0) return cast(ushort) (codepoint + delta);
                auto glyph = _ttfU16(font, rangeAddress + range + (codepoint - start) * 2);
                return glyph ? cast(ushort) (glyph + delta) : 0;
            }
            return 0;
        case 6:
            auto first = _ttfU16(font, map + 6);
            if (codepoint < first || codepoint >= first + _ttfU16(font, map + 8)) return 0;
            return _ttfU16(font, map + 10 + (codepoint - first) * 2);
        case 12:
        case 13:
            auto isSame = _ttfU16(font, map) == 13;
            foreach (i; 0 .. _ttfU32(font, map + 12)) {
                auto group = map + 16 + 12 * i;
                if (group + 12 > font.data.length) break;
                auto start = _ttfU32(font, group);
                if (codepoint < start || codepoint > _ttfU32(font, group + 4)) continue;
                return _ttfU32(font, group + 8) + (isSame ? 0 : codepoint - start);
            }
            return 0;
        default:
            return 0;
    }
}

int ttfAscent(ref TtfFont font) {
    return _ttfS16(font, font.hhea + 4);
}

float ttfScale(ref TtfFont font, float pixelHeight) {
    auto height = ttfAscent(font) - _ttfS16(font, font.hhea + 6);
    return height ? pixelHeight / height : 0.0f;
}

int ttfAdvance(ref TtfFont font, int glyph) {
    auto count = _ttfU16(font, font.hhea + 34);
    if (count == 0) return 0;
    return _ttfS16(font, font.hmtx + 4 * (glyph < count ? glyph : count - 1));
}

// Returns zero if the glyph has no outline.
uint _ttfGlyphOffset(ref TtfFont font, int glyph) {
    if (glyph < 0 || glyph >= font.glyphCount || font.locaFormat >= 2) return 0;
    uint a, b;
    if (font.locaFormat == 0) {
        a = _ttfU16(font, font.loca + glyph * 2) * 2;
        b = _ttfU16(font, font.loca + glyph * 2 + 2) * 2;
    } else {
        a = _ttfU32(font, font.loca + glyph * 4);
        b = _ttfU32(font, font.loca + glyph * 4 + 4);
    }
    return a == b ? 0 : font.glyf + a;
}

/// Returns the pixels that the glyph covers, relative to the pen position on the baseline.
IRect ttfBitmapBox(ref TtfFont font, int glyph, float scale) {
    auto g = _ttfGlyphOffset(font, glyph);
    if (!g) return IRect();
    auto x0 = cast(int) floor(_ttfS16(font, g + 2) * scale);
    auto y0 = cast(int) floor(-_ttfS16(font, g + 8) * scale);
    auto x1 = cast(int) ceil(_ttfS16(font, g + 6) * scale);
    auto y1 = cast(int) ceil(-_ttfS16(font, g + 4) * scale);
    return IRect(x0, y0, x1 - x0, y1 - y0);
}

// Adds the signed area of a line to the cells. A running sum over a row then gives the coverage of each pixel.
void _ttfLine(ref _TtfCanvas canvas, Vec2 a, Vec2 b) {
    if (a.y == b.y) return;
    auto direction = 1.0f;
    if (a.y > b.y) {
        auto temp = a;
        a = b;
        b = temp;
        direction = -1.0f;
    }
    auto slope = (b.x - a.x) / (b.y - a.y);
    auto x = a.y < 0.0f ? a.x - a.y * slope : a.x;
    auto last = min(cast(int) ceil(b.y), canvas.height);
    foreach (y; max(cast(int) a.y, 0) .. last) {
        auto row = canvas.cells.ptr + cast(Sz) y * (canvas.width + 2);
        auto dy = min(y + 1.0f, b.y) - max(cast(float) y, a.y);
        auto nextX = x + slope * dy;
        auto d = dy * direction;
        auto x0 = clamp(min(x, nextX), 0.0f, cast(float) canvas.width);
        auto x1 = clamp(max(x, nextX), 0.0f, cast(float) canvas.width);
        auto left = cast(int) x0;
        auto right = cast(int) ceil(x1);
        if (right <= left + 1) {
            auto middle = 0.5f * (x0 + x1) - left;
            row[left] += d - d * middle;
            row[left + 1] += d * middle;
        } else {
            auto s = 1.0f / (x1 - x0);
            auto first = x0 - left;
            auto a0 = 0.5f * s * (1.0f - first) * (1.0f - first);
            auto end = x1 - right + 1.0f;
            auto am = 0.5f * s * end * end;
            row[left] += d * a0;
            if (right == left + 2) {
                row[left + 1] += d * (1.0f - a0 - am);
            } else {
                auto a1 = s * (1.5f - first);
                row[left + 1] += d * (a1 - a0);
                foreach (i; left + 2 .. right - 1) row[i] += d * s;
                row[right - 1] += d * (1.0f - (a1 + (right - left - 3) * s) - am);
            }
            row[right] += d * am;
        }
        x = nextX;
    }
}

void _ttfCurve(ref _TtfCanvas canvas, Vec2 a, Vec2 control, Vec2 b) {
    auto bendX = a.x - 2.0f * control.x + b.x;
    auto bendY = a.y - 2.0f * control.y + b.y;
    auto count = 1 + cast(int) sqrt(sqrt(bendX * bendX + bendY * bendY) * 2.0f);
    auto previous = a;
    foreach (i; 1 .. count + 1) {
        auto t = i / cast(float) count;
        auto u = 1.0f - t;
        auto point = Vec2(
            u * u * a.x + 2.0f * u * t * control.x + t * t * b.x,
            u * u * a.y + 2.0f * u * t * control.y + t * t * b.y,
        );
        _ttfLine(canvas, previous, point);
        previous = point;
    }
}

void _ttfSimpleShape(ref TtfFont font, uint g, int contourCount, _TtfTransform transform, ref _TtfCanvas canvas) {
    auto ends = g + 10;
    Sz flagCursor = ends + contourCount * 2 + 2 + _ttfU16(font, ends + contourCount * 2);
    auto pointCount = _ttfU16(font, ends + contourCount * 2 - 2) + 1;

    // The flags are followed by all x values and then all y values.
    Sz xCursor = flagCursor;
    Sz xSize = 0;
    for (int i = 0; i < pointCount;) {
        auto flags = _ttfU8(font, xCursor++);
        auto count = 1;
        if (flags & 8) count += _ttfU8(font, xCursor++);
        xSize += count * ((flags & 2) ? 1 : ((flags & 16) ? 0 : 2));
        i += count;
    }
    Sz yCursor = xCursor + xSize;

    uint flags = 0;
    int repeat = 0;
    int x = 0;
    int y = 0;
    int contour = 0;
    int contourEnd = _ttfU16(font, ends);
    Vec2 start, current, control, firstControl;
    auto hasStart = false;
    auto hasControl = false;
    auto hasFirstControl = false;

    static Vec2 middle(Vec2 a, Vec2 b) {
        return Vec2((a.x + b.x) * 0.5f, (a.y + b.y) * 0.5f);
    }

    foreach (i; 0 .. pointCount) {
        if (repeat) {
            repeat -= 1;
        } else {
            flags = _ttfU8(font, flagCursor++);
            if (flags & 8) repeat = _ttfU8(font, flagCursor++);
        }
        if (flags & 2) {
            int dx = _ttfU8(font, xCursor++);
            x += (flags & 16) ? dx : -dx;
        } else if (!(flags & 16)) {
            x += _ttfS16(font, xCursor);
            xCursor += 2;
        }
        if (flags & 4) {
            int dy = _ttfU8(font, yCursor++);
            y += (flags & 32) ? dy : -dy;
        } else if (!(flags & 32)) {
            y += _ttfS16(font, yCursor);
            yCursor += 2;
        }

        auto point = transform.apply(x, y);
        auto isOnCurve = (flags & 1) != 0;
        if (!hasStart) {
            if (isOnCurve) {
                start = current = point;
                hasStart = true;
            } else if (!hasFirstControl) {
                firstControl = point;
                hasFirstControl = true;
            } else {
                start = current = middle(firstControl, point);
                control = point;
                hasStart = hasControl = true;
            }
        } else if (isOnCurve) {
            if (hasControl) _ttfCurve(canvas, current, control, point);
            else _ttfLine(canvas, current, point);
            current = point;
            hasControl = false;
        } else {
            if (hasControl) {
                auto next = middle(control, point);
                _ttfCurve(canvas, current, control, next);
                current = next;
            }
            control = point;
            hasControl = true;
        }

        if (i != contourEnd) continue;
        if (hasStart) {
            if (hasFirstControl) {
                if (hasControl) {
                    auto next = middle(control, firstControl);
                    _ttfCurve(canvas, current, control, next);
                    current = next;
                }
                _ttfCurve(canvas, current, firstControl, start);
            } else if (hasControl) {
                _ttfCurve(canvas, current, control, start);
            } else {
                _ttfLine(canvas, current, start);
            }
        }
        hasStart = hasControl = hasFirstControl = false;
        contour += 1;
        if (contour < contourCount) contourEnd = _ttfU16(font, ends + contour * 2);
    }
}

void _ttfShape(ref TtfFont font, int glyph, _TtfTransform transform, ref _TtfCanvas canvas, int depth) {
    auto g = _ttfGlyphOffset(font, glyph);
    if (!g || depth > 4) return;
    auto contourCount = _ttfS16(font, g);
    if (contourCount > 0) {
        _ttfSimpleShape(font, g, contourCount, transform, canvas);
        return;
    }
    if (contourCount == 0) return;

    // Compound shapes.
    Sz cursor = g + 10;
    uint flags = 32;
    while ((flags & 32) && cursor < font.data.length) {
        flags = _ttfU16(font, cursor);
        auto child = _ttfU16(font, cursor + 2);
        cursor += 4;
        auto part = _TtfTransform();
        if (flags & 2) {
            if (flags & 1) {
                part.x = _ttfS16(font, cursor);
                part.y = _ttfS16(font, cursor + 2);
            } else {
                part.x = cast(byte) _ttfU8(font, cursor);
                part.y = cast(byte) _ttfU8(font, cursor + 1);
            }
        }
        cursor += (flags & 1) ? 4 : 2;
        float next() {
            auto result = _ttfS16(font, cursor) / 16384.0f;
            cursor += 2;
            return result;
        }
        if (flags & 8) {
            part.a = part.d = next();
        } else if (flags & 64) {
            part.a = next();
            part.d = next();
        } else if (flags & 128) {
            part.a = next();
            part.b = next();
            part.c = next();
            part.d = next();
        }
        auto origin = transform.apply(part.x, part.y);
        auto combined = _TtfTransform(
            transform.a * part.a + transform.c * part.b,
            transform.b * part.a + transform.d * part.b,
            transform.a * part.c + transform.c * part.d,
            transform.b * part.c + transform.d * part.d,
            origin.x,
            origin.y,
        );
        _ttfShape(font, child, combined, canvas, depth + 1);
    }
}

/// Draws the glyph as white pixels with alpha into a part of the given pixels.
void ttfDrawGlyph(ref TtfFont font, int glyph, float scale, IRect box, Rgba* pixels, int stride) {
    if (box.size.x <= 0 || box.size.y <= 0) return;
    auto width = box.size.x;
    auto height = box.size.y;
    _ttfCells.resizeBlank(cast(Sz) (width + 2) * height);
    auto canvas = _TtfCanvas(_ttfCells.items, width, height);
    canvas.cells[] = 0.0f;
    auto transform = _TtfTransform(scale, 0.0f, 0.0f, -scale, -box.position.x, -box.position.y);
    _ttfShape(font, glyph, transform, canvas, 0);
    foreach (y; 0 .. height) {
        auto sum = 0.0f;
        foreach (x; 0 .. width) {
            sum += canvas.cells[cast(Sz) y * (width + 2) + x];
            auto coverage = min(sum < 0.0f ? -sum : sum, 1.0f);
            pixels[cast(Sz) y * stride + x] = Rgba(255, 255, 255, cast(ubyte) (coverage * 255.0f + 0.5f));
        }
    }
}
