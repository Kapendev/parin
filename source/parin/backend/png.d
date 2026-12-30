// ---
// Copyright 2026 Alexandros F. G. Kapretsos
// SPDX-License-Identifier: MIT
// Email: alexandroskapretsos@gmail.com
// Project: https://github.com/Kapendev/parin
// ---

// Ported from the PNG and zlib parts of `stb_image` (public domain, https://github.com/nothings/stb).

module parin.backend.png;

import parin.joka.math;
import parin.joka.memory;
import parin.joka.types;

enum pngMaxSide = 16384;

struct _PngHuffman {
    ushort[512] fast;
    ushort[16] firstCode;
    ushort[16] firstSymbol;
    uint[17] maxCode;
    ubyte[288] sizes;
    ushort[288] values;
}

struct _PngInflate {
    const(ubyte)[] input;
    Sz cursor;
    uint bits;
    int bitCount;
    ubyte[] output;
    Sz length;
    _PngHuffman lengths;
    _PngHuffman distances;
}

struct _PngHeader {
    int width;
    int height;
    int depth;
    int colorType;
    int interlace;
}

__gshared List!ubyte _pngData;
__gshared List!ubyte _pngRaw;
__gshared _PngInflate _pngInflate;

// @--
@trusted nothrow @nogc:

void pngFreeBuffers() {
    _pngData.free();
    _pngRaw.free();
}

uint _pngRead32(const(ubyte)[] data, Sz i) {
    return (data[i] << 24) | (data[i + 1] << 16) | (data[i + 2] << 8) | data[i + 3];
}

bool _pngReadHeader(const(ubyte)[] data, ref _PngHeader header) {
    static immutable ubyte[8] signature = [137, 80, 78, 71, 13, 10, 26, 10];
    if (data.length < 33 || data[0 .. 8] != signature[]) return false;
    header = _PngHeader(_pngRead32(data, 16), _pngRead32(data, 20), data[24], data[25], data[28]);
    if (header.width <= 0 || header.height <= 0 || header.width > pngMaxSide || header.height > pngMaxSide) return false;
    auto depth = header.depth;
    if (depth != 1 && depth != 2 && depth != 4 && depth != 8 && depth != 16) return false;
    if (header.colorType > 6 || header.colorType == 1 || header.colorType == 5) return false;
    return header.interlace <= 1;
}

/// Gets the size of a PNG image. Returns false if the data is not a PNG image.
bool pngSize(const(ubyte)[] data, out int width, out int height) {
    auto header = _PngHeader();
    if (!_pngReadHeader(data, header)) return false;
    width = header.width;
    height = header.height;
    return true;
}

uint _pngBits(ref _PngInflate z, int count) {
    while (z.bitCount <= 24) {
        if (z.cursor < z.input.length) z.bits |= cast(uint) z.input[z.cursor] << z.bitCount;
        z.cursor += 1;
        z.bitCount += 8;
    }
    auto result = z.bits & ((1u << count) - 1);
    z.bits >>= count;
    z.bitCount -= count;
    return result;
}

uint _pngReverse(uint code, int count) {
    uint result = 0;
    foreach (i; 0 .. count) result |= ((code >> i) & 1) << (count - 1 - i);
    return result;
}

bool _pngBuildHuffman(ref _PngHuffman h, const(ubyte)[] codeLengths) {
    int[17] sizes = 0;
    int[16] nextCode = 0;
    h.fast[] = 0;
    foreach (length; codeLengths) sizes[length] += 1;
    sizes[0] = 0;
    int code = 0;
    int symbol = 0;
    foreach (i; 1 .. 16) {
        nextCode[i] = code;
        h.firstCode[i] = cast(ushort) code;
        h.firstSymbol[i] = cast(ushort) symbol;
        code += sizes[i];
        if (sizes[i] && code - 1 >= (1 << i)) return false;
        h.maxCode[i] = code << (16 - i);
        code <<= 1;
        symbol += sizes[i];
    }
    h.maxCode[16] = 0x10000;
    foreach (i, length; codeLengths) {
        if (!length) continue;
        auto slot = nextCode[length] - h.firstCode[length] + h.firstSymbol[length];
        h.sizes[slot] = length;
        h.values[slot] = cast(ushort) i;
        if (length <= 9) {
            for (auto j = _pngReverse(nextCode[length], length); j < 512; j += 1 << length) {
                h.fast[j] = cast(ushort) ((length << 9) | slot);
            }
        }
        nextCode[length] += 1;
    }
    return true;
}

int _pngDecodeSymbol(ref _PngInflate z, ref _PngHuffman h) {
    _pngBits(z, 0);
    auto entry = h.fast[z.bits & 511];
    if (entry) {
        _pngBits(z, entry >> 9);
        return h.values[entry & 511];
    }
    auto code = _pngReverse(z.bits & 0xFFFF, 16);
    int length = 10;
    while (code >= h.maxCode[length]) length += 1;
    if (length >= 16) return -1;
    auto slot = (code >> (16 - length)) - h.firstCode[length] + h.firstSymbol[length];
    if (slot >= 288 || h.sizes[slot] != length) return -1;
    _pngBits(z, length);
    return h.values[slot];
}

bool _pngBlock(ref _PngInflate z) {
    static immutable ushort[29] lengthBase = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258];
    static immutable ubyte[29] lengthExtra = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0];
    static immutable ushort[30] distanceBase = [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577];
    static immutable ubyte[30] distanceExtra = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13];

    while (true) {
        auto symbol = _pngDecodeSymbol(z, z.lengths);
        if (symbol < 0 || symbol > 285) return false;
        if (symbol == 256) return true;
        if (symbol < 256) {
            if (z.length >= z.output.length) return false;
            z.output[z.length++] = cast(ubyte) symbol;
            continue;
        }
        symbol -= 257;
        Sz length = lengthBase[symbol] + _pngBits(z, lengthExtra[symbol]);
        auto code = _pngDecodeSymbol(z, z.distances);
        if (code < 0 || code > 29) return false;
        Sz distance = distanceBase[code] + _pngBits(z, distanceExtra[code]);
        if (distance > z.length || z.length + length > z.output.length) return false;
        foreach (i; 0 .. length) z.output[z.length + i] = z.output[z.length + i - distance];
        z.length += length;
    }
}

bool _pngDynamicTables(ref _PngInflate z) {
    static immutable ubyte[19] order = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15];
    ubyte[19] codeSizes = 0;
    ubyte[288 + 32] sizes = 0;
    auto literalCount = _pngBits(z, 5) + 257;
    auto distanceCount = _pngBits(z, 5) + 1;
    auto codeCount = _pngBits(z, 4) + 4;
    foreach (i; 0 .. codeCount) codeSizes[order[i]] = cast(ubyte) _pngBits(z, 3);
    if (!_pngBuildHuffman(z.lengths, codeSizes[])) return false;

    auto total = literalCount + distanceCount;
    uint n = 0;
    while (n < total) {
        auto symbol = _pngDecodeSymbol(z, z.lengths);
        if (symbol < 0 || symbol > 18) return false;
        if (symbol < 16) {
            sizes[n++] = cast(ubyte) symbol;
            continue;
        }
        ubyte fill = 0;
        uint count = 0;
        if (symbol == 16) {
            if (n == 0) return false;
            fill = sizes[n - 1];
            count = _pngBits(z, 2) + 3;
        } else {
            count = symbol == 17 ? _pngBits(z, 3) + 3 : _pngBits(z, 7) + 11;
        }
        if (n + count > total) return false;
        sizes[n .. n + count] = fill;
        n += count;
    }
    return _pngBuildHuffman(z.lengths, sizes[0 .. literalCount]) && _pngBuildHuffman(z.distances, sizes[literalCount .. total]);
}

bool _pngUnzip(const(ubyte)[] input, ubyte[] output) {
    auto z = &_pngInflate;
    z.input = input;
    z.cursor = 2; // Skips the zlib header.
    z.bits = 0;
    z.bitCount = 0;
    z.output = output;
    z.length = 0;

    auto isLast = false;
    while (!isLast) {
        if (z.cursor - z.bitCount / 8 > input.length) return false; // Truncated data.
        isLast = _pngBits(*z, 1) != 0;
        auto type = _pngBits(*z, 2);
        if (type == 0) {
            _pngBits(*z, z.bitCount & 7);
            auto length = _pngBits(*z, 16);
            _pngBits(*z, 16);
            if (z.length + length > output.length) return false;
            foreach (i; 0 .. length) output[z.length++] = cast(ubyte) _pngBits(*z, 8);
        } else if (type == 1) {
            ubyte[288] sizes = 8;
            ubyte[30] distanceSizes = 5;
            sizes[144 .. 256] = 9;
            sizes[256 .. 280] = 7;
            _pngBuildHuffman(z.lengths, sizes[]);
            _pngBuildHuffman(z.distances, distanceSizes[]);
            if (!_pngBlock(*z)) return false;
        } else if (type == 2) {
            if (!_pngDynamicTables(*z) || !_pngBlock(*z)) return false;
        } else {
            return false;
        }
    }
    return z.length == output.length;
}

int _pngPaeth(int a, int b, int c) {
    auto p = a + b - c;
    auto pa = p > a ? p - a : a - p;
    auto pb = p > b ? p - b : b - p;
    auto pc = p > c ? p - c : c - p;
    if (pa <= pb && pa <= pc) return a;
    return pb <= pc ? b : c;
}

/// Decodes a PNG image into the given pixels. The length of the pixels must match the image size.
bool pngDecode(const(ubyte)[] data, Rgba[] pixels) {
    static immutable ubyte[7] channelCounts = [1, 0, 3, 1, 2, 0, 4];
    // The first seven passes are for interlaced images and the last one is for the others.
    static immutable ubyte[8] startX = [0, 4, 0, 2, 0, 1, 0, 0];
    static immutable ubyte[8] startY = [0, 0, 4, 0, 2, 0, 1, 0];
    static immutable ubyte[8] stepX = [8, 8, 4, 4, 2, 2, 1, 1];
    static immutable ubyte[8] stepY = [8, 8, 8, 4, 4, 2, 2, 1];

    auto header = _PngHeader();
    if (!_pngReadHeader(data, header)) return false;
    if (pixels.length != cast(Sz) header.width * header.height) return false;

    Rgba[256] palette = Rgba(0, 0, 0, 255);
    int[3] transparent = -1;
    _pngData.clear();
    Sz i = 8;
    while (i + 12 <= data.length) {
        Sz length = _pngRead32(data, i);
        auto type = cast(const(char)[]) data[i + 4 .. i + 8];
        if (length > data.length - i - 12) return false;
        auto chunk = data[i + 8 .. i + 8 + length];
        if (type == "PLTE") {
            foreach (j; 0 .. min(length / 3, 256)) palette[j] = Rgba(chunk[j * 3], chunk[j * 3 + 1], chunk[j * 3 + 2], 255);
        } else if (type == "tRNS") {
            if (header.colorType == 3) {
                foreach (j; 0 .. min(length, 256)) palette[j].a = chunk[j];
            } else {
                foreach (j; 0 .. min(length / 2, 3)) transparent[j] = (chunk[j * 2] << 8) | chunk[j * 2 + 1];
            }
        } else if (type == "IDAT") {
            auto oldLength = _pngData.length;
            _pngData.resizeBlank(oldLength + length);
            jokaMemcpy(_pngData.items.ptr + oldLength, chunk.ptr, length);
        } else if (type == "IEND") {
            break;
        }
        i += length + 12;
    }

    int channels = channelCounts[header.colorType];
    auto firstPass = header.interlace ? 0 : 7;
    auto lastPass = header.interlace ? 7 : 8;
    auto bitsPerPixel = channels * header.depth;
    Sz rawSize = 0;
    foreach (pass; firstPass .. lastPass) {
        auto w = (header.width - startX[pass] + stepX[pass] - 1) / stepX[pass];
        auto h = (header.height - startY[pass] + stepY[pass] - 1) / stepY[pass];
        if (w && h) rawSize += (cast(Sz) (w * bitsPerPixel + 7) / 8 + 1) * h;
    }
    _pngRaw.resizeBlank(rawSize);
    if (!_pngUnzip(_pngData.items, _pngRaw.items)) return false;

    auto bytesPerPixel = max(bitsPerPixel / 8, 1);
    auto raw = _pngRaw.items.ptr;
    foreach (pass; firstPass .. lastPass) {
        auto x0 = startX[pass];
        auto y0 = startY[pass];
        auto dx = stepX[pass];
        auto dy = stepY[pass];
        auto w = (header.width - x0 + dx - 1) / dx;
        auto h = (header.height - y0 + dy - 1) / dy;
        if (w <= 0 || h <= 0) continue;
        auto stride = (w * bitsPerPixel + 7) / 8;
        ubyte* previous = null;
        foreach (row; 0 .. h) {
            auto filter = *raw++;
            auto line = raw;
            raw += stride;
            foreach (j; 0 .. stride) {
                int a = j >= bytesPerPixel ? line[j - bytesPerPixel] : 0;
                int b = previous ? previous[j] : 0;
                int c = previous && j >= bytesPerPixel ? previous[j - bytesPerPixel] : 0;
                switch (filter) {
                    case 1: line[j] += a; break;
                    case 2: line[j] += b; break;
                    case 3: line[j] += (a + b) / 2; break;
                    case 4: line[j] += _pngPaeth(a, b, c); break;
                    default: break;
                }
            }
            previous = line;

            foreach (x; 0 .. w) {
                int[4] value = 0;
                foreach (channel; 0 .. channels) {
                    auto n = x * channels + channel;
                    if (header.depth == 16) {
                        value[channel] = (line[n * 2] << 8) | line[n * 2 + 1];
                    } else if (header.depth == 8) {
                        value[channel] = line[n];
                    } else {
                        auto bit = n * header.depth;
                        value[channel] = (line[bit / 8] >> (8 - header.depth - bit % 8)) & ((1 << header.depth) - 1);
                    }
                }
                ubyte to8(int v) {
                    if (header.depth == 16) return cast(ubyte) (v >> 8);
                    return cast(ubyte) (v * 255 / ((1 << header.depth) - 1));
                }
                auto color = Rgba();
                switch (header.colorType) {
                    case 0:
                        auto gray = to8(value[0]);
                        color = Rgba(gray, gray, gray, value[0] == transparent[0] ? 0 : 255);
                        break;
                    case 2:
                        auto isClear = value[0] == transparent[0] && value[1] == transparent[1] && value[2] == transparent[2];
                        color = Rgba(to8(value[0]), to8(value[1]), to8(value[2]), isClear ? 0 : 255);
                        break;
                    case 3:
                        color = palette[value[0] & 255];
                        break;
                    case 4:
                        auto gray = to8(value[0]);
                        color = Rgba(gray, gray, gray, to8(value[1]));
                        break;
                    default:
                        color = Rgba(to8(value[0]), to8(value[1]), to8(value[2]), to8(value[3]));
                        break;
                }
                pixels[cast(Sz) (y0 + row * dy) * header.width + x0 + x * dx] = color;
            }
        }
    }
    return true;
}
