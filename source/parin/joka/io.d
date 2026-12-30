// ---
// Copyright 2026 Alexandros F. G. Kapretsos
// SPDX-License-Identifier: MIT
// Email: alexandroskapretsos@gmail.com
// Project: https://github.com/Kapendev/joka
// ---

/// The `io` module provides input and output functions such as file reading.
module parin.joka.io;

import parin.joka.memory;
import parin.joka.types;

version (Emscripten) {
    import stdc = parin.joka.stdc;
} else version (WASI) {
    import wasi = parin.joka.wasip1;
} else version (WASM4) {
    version = ReadWriteFileIsEmpty;
    import wasm4 = parin.joka.wasm4;
} else {
    import stdc = parin.joka.stdc;
}

/// Standard OS streams.
enum StdStream : ubyte {
    input,  /// Standard input.
    output, /// Standard output.
    error,  /// Standard error.
}

/// Writes text to a standard stream and returns the bytes written.
@trusted nothrow @nogc
Sz stdWrite(IStr text, StdStream stream = StdStream.output) {
    if (text.length == 0 || stream == StdStream.input) return 0;

    Sz result = 0;
    version (Emscripten) {
        result = stdc.fwrite(text.ptr, 1, text.length, stream == StdStream.output ? stdc.stdout : stdc.stderr);
    } else version (WASI) {
        auto wasiBytes = wasi.Size();
        auto wasiText = wasi.toCiovec(text);
        wasi.fdWrite(stream == StdStream.output ? wasi.stdout : wasi.stderr, &wasiText, 1, &wasiBytes);
        result = wasiBytes;
    } else version (WASM4) {
        char[64] buffer = void;
        auto length = text.length < buffer.length ? text.length : buffer.length - 1; // NOTE: Long text is truncated.
        buffer.copyChars(text[0 .. length]);
        buffer[length] = '\0';
        wasm4.trace(buffer.ptr);
        result = length;
    } else {
        result = stdc.fwrite(text.ptr, 1, text.length, stream == StdStream.output ? stdc.stdout : stdc.stderr);
    }
    return result;
}

/// Reads from a standard stream and returns the bytes read.
@trusted nothrow @nogc
Sz stdRead(Str buffer, StdStream stream = StdStream.input) {
    if (buffer.length == 0 || stream != StdStream.input) return 0;
    version (Emscripten) {
        return stdc.fread(buffer.ptr, 1, buffer.length, stdc.stdin);
    } else version (WASI) {
        auto wasiBytes = wasi.Size();
        auto wasiBuffer = wasi.toIovec(buffer);
        wasi.fdRead(wasi.stdin, &wasiBuffer, 1, &wasiBytes);
        return wasiBytes;
    } else version (WASM4) {
        return 0;
    } else {
        return stdc.fread(buffer.ptr, 1, buffer.length, stdc.stdin);
    }
}

/// Prints formatted text to stdout.
/// For details on formatting, see the `fmtIntoBuffer` function.
Sz printf(StdStream stream = StdStream.output, A...)(IStr fmtStr, A args) {
    return stdWrite(fmtStr.fmt(args), stream);
}

/// Prints formatted text to stdout.
/// For details on formatting, see the `fmtIntoBuffer` function.
Sz printf(StdStream stream = StdStream.output, A...)(InterpolationHeader header, A args, InterpolationFooter footer) {
    mixin interpolationFmtParts!A;
    mixin("return printf!stream(fmtStr,", fmtArgs, ");");
}

/// Prints text to stdout.
Sz print(StdStream stream = StdStream.output, A...)(A args) {
    Sz result = 0;
    static if (is(A[0] == Sep)) {
        static foreach (i, arg; args[1 .. $]) {
            if (i) result += printf!stream("{}", args[0].value);
            result += printf!stream("{}", arg);
        }
    } else {
        static foreach (arg; args) {
            result += printf!stream("{}", arg);
        }
    }
    return result;
}

/// Prints text with a new line at the end to stdout.
Sz println(StdStream stream = StdStream.output, A...)(A args) {
    Sz result = 0;
    result += print!stream(args);
    result += print!stream(eol);
    return result;
}

version (WASI) {
    // Paths are relative to the first preopened directory, which is file descriptor 3.
    @trusted nothrow @nogc
    bool _openWasiFile(IStr path, bool isWriting, wasi.Fd* fd) {
        while (path.length && path[0] == '/') path = path[1 .. $];
        auto flags = cast(wasi.OFlags) (isWriting ? wasi.OFlag.creat | wasi.OFlag.trunc : wasi.OFlag.none);
        auto rights = isWriting ? wasi.Right.fdWrite : wasi.Right.fdRead | wasi.Right.fdSeek;
        return wasi.pathOpen(wasi.Fd(3), wasi.LookupFlag.symlinkFollow, path.ptr, path.length, flags, rights, 0, wasi.FdFlag.none, fd) == wasi.Errno.success;
    }
}

/// Reads an file in one go and store the data inside a buffer.
@trusted nothrow @nogc
Fault readFileIntoBuffer(L = LStr)(IStr path, ref L listBuffer, bool binaryMode) {
    version (WASI) {
        auto fd = wasi.Fd();
        if (!_openWasiFile(path, false, &fd)) return Fault.cannotOpen;
        scope (exit) wasi.fdClose(fd);

        wasi.FileSize size, position;
        if (wasi.fdSeek(fd, 0, wasi.Whence.end, &size) || wasi.fdSeek(fd, 0, wasi.Whence.set, &position)) return Fault.cannotRead;
        auto length = cast(Sz) size;
        auto fullLength = length + !binaryMode;
        static if (L.hasFixedCapacity) {
            if (listBuffer.capacity < fullLength) return Fault.overflow;
        }
        listBuffer.resizeBlank(fullLength);
        if (listBuffer.length != fullLength) return Fault.overflow;
        if (!binaryMode) {
            listBuffer[$ - 1] = '\0';
            listBuffer.resizeBlank(length);
        }

        Sz done = 0;
        while (done < length) {
            auto buffer = wasi.toIovec(listBuffer.items[done .. $]);
            wasi.Size count;
            if (wasi.fdRead(fd, &buffer, 1, &count) || count == 0) return Fault.cannotRead;
            done += count;
        }
        return Fault.none;
    } else version (ReadWriteFileIsEmpty) {
        return Fault.some;
    } else {
        auto pathStrz = path.toStrz();
        if (!pathStrz.isSome) return Fault.overflow;
        auto file = stdc.fopen(pathStrz.xx, binaryMode ? "rb" : "r");
        if (file == null) return Fault.cannotOpen;

        if (stdc.fseek(file, 0, stdc.SEEK_END) != 0) {
            stdc.fclose(file);
            return Fault.cannotRead;
        }
        auto fileSize = stdc.ftell(file);
        if (fileSize < 0) {
            stdc.fclose(file);
            return Fault.cannotRead;
        }
        if (stdc.fseek(file, 0, stdc.SEEK_SET) != 0) {
            stdc.fclose(file);
            return Fault.cannotRead;
        }

        static if (L.hasFixedCapacity) {
            if (listBuffer.capacity < fileSize + !binaryMode) {
                stdc.fclose(file);
                return Fault.overflow;
            }
        }
        listBuffer.resizeBlank(fileSize);
        if (!binaryMode) {
            listBuffer.resizeBlank(fileSize + 1);
            listBuffer[$ - 1] = '\0';
            listBuffer.resizeBlank(fileSize);
        }
        if (listBuffer.length != cast(Sz) fileSize) {
            stdc.fclose(file);
            return Fault.overflow;
        }
        auto readCount = stdc.fread(listBuffer.items.ptr, 1, fileSize, file);
        if (readCount != cast(Sz) fileSize) { // NOTE: In text mode, some platforms convert line endings, so fewer bytes than the file size can be a valid read.
            if (binaryMode || stdc.ferror(file) != 0) {
                stdc.fclose(file);
                return Fault.cannotRead;
            }
            if (!binaryMode) {
                listBuffer[readCount] = '\0';
            }
            listBuffer.resizeBlank(readCount);
        }
        if (stdc.fclose(file) != 0) return Fault.cannotClose;
        return Fault.none;
    }
}

/// Reads an file in one go and store the data inside a buffer.
@safe nothrow @nogc
Fault readTextIntoBuffer(L = LStr)(IStr path, ref L listBuffer) {
    return readFileIntoBuffer(path, listBuffer, false);
}

/// Reads an file in one go and store the data inside a buffer.
@safe nothrow @nogc
Fault readBytesIntoBuffer(L = LStr)(IStr path, ref L listBuffer) {
    return readFileIntoBuffer(path, listBuffer, true);
}

/// Reads an file in one go and store the data inside a new list. The list must be freed.
@safe nothrow @nogc
Maybe!LStr readFile(IStr path, bool binaryMode) {
    LStr value;
    auto fault = readFileIntoBuffer(path, value, binaryMode);
    if (fault) value.free();
    auto result = Maybe!LStr(value, fault);
    return result;
}

/// Reads an file in one go and store the data inside a new list. The list must be freed.
@safe nothrow @nogc
Maybe!LStr readText(IStr path) {
    return readFile(path, false);
}

/// Reads an file in one go and store the data inside a new list. The list must be freed.
@safe nothrow @nogc
Maybe!LStr readBytes(IStr path) {
    return readFile(path, true);
}

/// Writes a file.
@trusted nothrow @nogc
Fault writeFile(IStr path, IStr text, bool binaryMode) {
    version (WASI) {
        auto fd = wasi.Fd();
        if (!_openWasiFile(path, true, &fd)) return Fault.cannotOpen;
        scope (exit) wasi.fdClose(fd);

        Sz done = 0;
        while (done < text.length) {
            auto buffer = wasi.toCiovec(text[done .. $]);
            wasi.Size count;
            if (wasi.fdWrite(fd, &buffer, 1, &count) || count == 0) return Fault.cannotWrite;
            done += count;
        }
        return Fault.none;
    } else version (ReadWriteFileIsEmpty) {
        return Fault.some;
    } else {
        auto pathStrz = path.toStrz();
        if (!pathStrz.isSome) return Fault.overflow;
        auto file = stdc.fopen(pathStrz.xx(), binaryMode ? "wb" : "w");
        if (file == null) return Fault.cannotOpen;
        if (stdc.fwrite(text.ptr, char.sizeof, text.length, file) != text.length) {
            stdc.fclose(file);
            return Fault.cannotWrite;
        }
        if (stdc.fclose(file) != 0) {
            return Fault.cannotClose;
        }
        return Fault.none;
    }
}

/// Writes a file.
@safe nothrow @nogc
Fault writeText(IStr path, IStr text) {
    return writeFile(path, text, false);
}

/// Writes a file.
@safe nothrow @nogc
Fault writeBytes(IStr path, IStr bytes) {
    return writeFile(path, bytes, true);
}

// Function test.
unittest {
    assert(readText("").isSome == false);
    assert(writeText("", "") != Fault.none);
}

// Round trip and failure test.
version (ReadWriteFileIsEmpty) {} else unittest {
    enum path = "/tmp/joka_io_test.txt";
    version (Posix) {
        assert(writeBytes(path, "hello\nworld") == Fault.none);
        auto data = readBytes(path);
        assert(data.isSome);
        assert(data.xx.items == "hello\nworld");
        data.xx.free();
        // A path that is too long must fail and not crash.
        char[defaultAsciiBufferSize + 8] longPath = 'a';
        assert(readBytes(longPath[]).isSome == false);
        assert(writeBytes(longPath[], "") == Fault.overflow);
    }
}
