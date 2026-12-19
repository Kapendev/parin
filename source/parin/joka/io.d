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

// TODO: Should be changed with something better?
//   There could be a backend file like in Parin that has an IO interface.
version (Emscripten) {
    import stdc = parin.joka.stdc;
} else version (WASI) {
    version = ReadWriteFileIsEmpty;
    import wasi = parin.joka.wasip1;
} else version (WASM4) {
    version = ReadWriteFileIsEmpty;
    import wasm4 = parin.joka.wasm4;
} else {
    import stdc = parin.joka.stdc;
}

// NOTE: Looks like a bad idea, but anyway. Will change it maybe one day when I go do IO stuff and not game stuff.
enum StdStream : ubyte {
    input,
    output,
    error,
}

/// Basic print function that returns the bytes written.
@trusted nothrow @nogc
void basicPrint(IStr text, StdStream stream = StdStream.output, Sz* writtenCount = null) {
    if (writtenCount) *writtenCount = 0;
    if (text.length == 0 || stream == StdStream.input) return;
    version (Emscripten) {
        auto targetStream = stream == StdStream.output ? stdc.stdout : stdc.stderr;
        auto stdcBytes = stdc.fwrite(text.ptr, 1, text.length, targetStream);
        if (writtenCount) *writtenCount = stdcBytes;
    } else version (WASI) {
        auto targetStream = stream == StdStream.output ? wasi.stdout : wasi.stderr;
        auto wasiBytes = wasi.Size();
        auto wasiText = wasi.toCiovec(text);
        wasi.fdWrite(targetStream, &wasiText, 1, &wasiBytes);
        if (writtenCount) *writtenCount = wasiBytes;
    } else version (WASM4) {
        char[128] buffer = void;
        if (buffer.length < text.length + 1) return;
        buffer.copyChars(text);
        buffer[text.length] = '\0';
        wasm4.trace(buffer.ptr);
        if (writtenCount) *writtenCount = text.length;
    } else {
        auto targetStream = stream == StdStream.output ? stdc.stdout : stdc.stderr;
        auto stdcBytes = stdc.fwrite(text.ptr, 1, text.length, targetStream);
        if (writtenCount) *writtenCount = stdcBytes;
    }
}

/// Basic print function that returns the bytes written.
@trusted nothrow @nogc
void basicPrint(IStr text, StdStream stream = StdStream.output, ref Sz writtenCount) {
    basicPrint(text, stream, &writtenCount);
}

/// Prints formatted text to stdout.
/// For details on formatting, see the `fmtIntoBuffer` function.
void printf(StdStream stream = StdStream.output, A...)(IStr fmtStr, A args) {
    basicPrint(fmtStr.fmt(args), stream);
}

/// Prints formatted text to stdout.
/// For details on formatting, see the `fmtIntoBuffer` function.
void printf(StdStream stream = StdStream.output, A...)(InterpolationHeader header, A args, InterpolationFooter footer) {
    // NOTE: Both `fmtStr` and `fmtArgs` can be copy-pasted when working with IES. Main copy is in the `fmt` function.
    enum fmtStr = () {
        Str result;
        static foreach (i, T; A) {
            static if (isInterLitType!T) { result ~= args[i].toString(); }
            else static if (isInterExpType!T) { result ~= defaultAsciiFmtArgStr; }
        }
        return result;
    }();
    enum fmtArgs = () {
        Str result;
        static foreach (i, T; A) {
            static if (isInterLitType!T || isInterExpType!T) {}
            else { result ~= "args[" ~ i.stringof ~ "],"; }
        }
        return result;
    }();
    mixin("printf(fmtStr,", fmtArgs, ");");
}

/// Prints formatted text with a new line at the end to stdout.
/// For details on formatting, see the `fmtIntoBuffer` function.
@trusted
void printfln(StdStream stream = StdStream.output, A...)(IStr fmtStr, A args) {
    version (JokaPrintfOnly) {
        static assert(0, "Some `print`, `println`, and `printfln` style functions are disabled under `JokaPrintfOnly`. Use `printf` style functions.");
    }

    auto text = fmtStr.fmt(args);
    auto textData = cast(Str) text.ptr[0 .. defaultAsciiFmtBufferSize];
    if (text.length >= textData.length - eolStr.length) return;
    static if (eolStr.length == 1) {
        textData[text.length] = eolStr[0];
        basicPrint(textData[0 .. text.length + 1], stream);
    } else {
        textData[text.length] = eolStr[0];
        textData[text.length + 1] = eolStr[1];
        basicPrint(textData[0 .. text.length + 2], stream);
    }
}

/// Prints formatted text with a new line at the end to stdout.
/// For details on formatting, see the `fmtIntoBuffer` function.
void printfln(StdStream stream = StdStream.output, A...)(InterpolationHeader header, A args, InterpolationFooter footer) {
    // NOTE: Both `fmtStr` and `fmtArgs` can be copy-pasted when working with IES. Main copy is in the `fmt` function.
    enum fmtStr = () {
        Str result;
        static foreach (i, T; A) {
            static if (isInterLitType!T) { result ~= args[i].toString(); }
            else static if (isInterExpType!T) { result ~= defaultAsciiFmtArgStr; }
        }
        return result;
    }();
    enum fmtArgs = () {
        Str result;
        static foreach (i, T; A) {
            static if (isInterLitType!T || isInterExpType!T) {}
            else { result ~= "args[" ~ i.stringof ~ "],"; }
        }
        return result;
    }();
    mixin("printfln(fmtStr,", fmtArgs, ");");
}

/// Prints text to stdout.
void print(StdStream stream = StdStream.output, A...)(A args) {
    version (JokaPrintfOnly) {
        static assert(0, "Some `print`, `println`, and `printfln` style functions are disabled under `JokaPrintfOnly`. Use `printf` style functions.");
    }

    static if (is(A[0] == Sep)) {
        static foreach (i, arg; args[1 .. $]) {
            if (i) printf!stream("{}", args[0].value);
            printf!stream("{}", arg);
        }
    } else {
        static foreach (arg; args) {
            printf!stream("{}", arg);
        }
    }
}

/// Prints text with a new line at the end to stdout.
void println(StdStream stream = StdStream.output, A...)(A args) {
    version (JokaPrintfOnly) {
        static assert(0, "Some `print`, `println`, and `printfln` style functions are disabled under `JokaPrintfOnly`. Use `printf` style functions.");
    }

    print!stream(args);
    print!stream(eolStr);
}

/// Prints formatted text to stderr.
/// For details on formatting, see the `fmtIntoBuffer` function.
void eprintf(A...)(IStr fmtStr, A args) {
    printf!(StdStream.error)(fmtStr, args);
}

/// Prints formatted text to stderr.
/// For details on formatting, see the `fmtIntoBuffer` function.
void eprintf(A...)(InterpolationHeader header, A args, InterpolationFooter footer) {
    printf!(StdStream.error)(header, args, footer);
}

/// Prints formatted text with a new line at the end to stderr.
/// For details on formatting, see the `fmtIntoBuffer` function.
void eprintfln(A...)(IStr fmtStr, A args) {
    printfln!(StdStream.error)(fmtStr, args);
}

/// Prints formatted text with a new line at the end to stderr.
/// For details on formatting, see the `fmtIntoBuffer` function.
void eprintfln(A...)(InterpolationHeader header, A args, InterpolationFooter footer) {
    printfln!(StdStream.error)(header, args, footer);
}

/// Prints text to stderr.
void eprint(A...)(A args) {
    print!(StdStream.error)(args);
}

/// Prints text with a new line at the end to stderr.
void eprintln(A...)(A args) {
    println!(StdStream.error)(args);
}

/// Basic print function that can be used with types that have an `EchonFunc` field.
/// Works like the `echo -n` command in POS*X compliant shells.
@safe nothrow @nogc
void echon(IStr[] text...) {
    foreach (part; text) basicPrint(part);
}

/// Basic print function that can be used with types that have an `EchonFunc` field.
/// Works like the `echo` command in POS*X compliant shells.
@safe nothrow @nogc
void echo(IStr[] text...) {
    echon(text);
    echon(eolStr);
}

/// Reads an file in one go and store the data inside a buffer.
@trusted nothrow @nogc
Fault readFileIntoBuffer(L = LStr)(IStr path, ref L listBuffer, bool binaryMode) {
    version (ReadWriteFileIsEmpty) {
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
    version (ReadWriteFileIsEmpty) {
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
