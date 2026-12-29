// ---
// Copyright 2026 Alexandros F. G. Kapretsos
// SPDX-License-Identifier: MIT
// Email: alexandroskapretsos@gmail.com
// Project: https://github.com/Kapendev/joka
// ---

// TODO: I need to write a style guide, or at least write down how attributes should be used.

/// The `memory` module provides functions for dealing with memory and various general-purpose containers.
/// `List`, `BufferList`, and `FixedList` are the "basic" containers.
/// Most other containers can accept one of those to adjust their allocation strategy.
module parin.joka.memory;

import parin.joka.types;

MemoryContext _memoryContext;

debug {
    version (D_BetterC) {
        enum isTrackingMemory = false;
    } else {
        enum isTrackingMemory = true;

        _MemoryTrackingState _memoryTrackingState;

        struct _MemoryTrackingState {
            _MemoryTrackingStateMallocInfo[void*] table;
            Sz totalBytes;
        }

        struct _MemoryTrackingStateMallocInfo {
            IStr file;
            Sz line;
            Sz size;
            bool canIgnore;
        }
    }
} else {
    enum isTrackingMemory = false;
}

enum defaultJokaMemoryAlignment = 16;

// NOTE: The methods of `MemoryContext` are helpers that avoid `void*` mistakes.
/// A dynamic allocator API.
struct MemoryContext {
    void* allocatorState;             /// The state passed to the realloc function.
    AllocatorReallocFunc reallocFunc; /// The realloc function. It defines how the state is used.

    // @--
    @system nothrow @nogc pragma(inline, true):

    /// Allocates a block of memory.
    void* malloc(Sz alignment, Sz size, IStr file, Sz line) {
        return reallocFunc(allocatorState, alignment, null, 0, size, file, line);
    }

    /// Reallocates a block of memory.
    void* realloc(Sz alignment, void* oldPtr, Sz oldSize, Sz newSize, IStr file, Sz line) {
        return reallocFunc(allocatorState, alignment, oldPtr, oldSize, newSize, file, line);
    }

    /// Frees a block of memory.
    void free(Sz alignment, void* oldPtr, Sz oldSize, IStr file, Sz line) {
        reallocFunc(allocatorState, alignment, oldPtr, oldSize, 0, file, line);
    }
}

@system nothrow @nogc {
    alias AllocatorMallocFunc  = void* function(void* allocatorState, Sz alignment, Sz size, IStr file, Sz line);
    alias AllocatorReallocFunc = void* function(void* allocatorState, Sz alignment, void* oldPtr, Sz oldSize, Sz newSize, IStr file, Sz line);
    alias AllocatorFreeFunc    = void  function(void* allocatorState, Sz alignment, void* oldPtr, Sz oldSize, IStr file, Sz line);
}

/// Replaces the global memory context for the current scope with the given allocator.
struct ScopedMemoryContext {
    MemoryContext _previousMemoryContext;

    // @--
    @safe nothrow @nogc pragma(inline, true):

    @disable this();

    this(MemoryContext newContext) {
        this._previousMemoryContext = _memoryContext;
        _memoryContext = newContext;
    }

    ~this() {
        _memoryContext = _previousMemoryContext;
    }
}

/// Replaces the global memory context for the current scope with the default allocator.
@safe nothrow @nogc
ScopedMemoryContext ScopedMemoryContextDefault() {
    auto context = MemoryContext();
    jokaRestoreDefaultAllocatorSetup(context);
    return ScopedMemoryContext(context);
}

// NOTE: Memory allocation related things are here.
//   The attributes here might feel a bit random.
//   For example, you could make malloc functions trusted.
//   I am not the best at adding attributes, and I don't really care.
@system nothrow @nogc {
    version (JokaCustomMemory) {
        extern(C) void* jokaSystemRealloc(void* ptr, Sz size, Sz oldSize = 0, IStr file = __FILE__, Sz line = __LINE__);

        extern(C) void* jokaSystemMalloc(Sz size, IStr file = __FILE__, Sz line = __LINE__) {
            return jokaSystemRealloc(null, size, 0, file, line);
        }

        extern(C) void jokaSystemFree(void* ptr, Sz oldSize = 0, IStr file = __FILE__, Sz line = __LINE__) {
            jokaSystemRealloc(ptr, 0, oldSize, file, line);
        }
    } else version (JokaGcMemory) {
        import memoryd = core.memory;

        void* jokaSystemMalloc(Sz size, IStr file = __FILE__, Sz line = __LINE__) {
            alias F = extern(C) void* function(ulong sz, uint ba = 0, TypeInfo ti = null) @system nothrow @nogc;
            auto f = cast(F) &memoryd.GC.malloc;
            return f(size);
        }

        void* jokaSystemRealloc(void* ptr, Sz size, Sz oldSize = 0, IStr file = __FILE__, Sz line = __LINE__) {
            alias F = extern(C) void* function(void* p, ulong sz, uint ba = 0, TypeInfo ti = null) @system nothrow @nogc;
            auto f = cast(F) &memoryd.GC.realloc;
            if (size == 0) return null; else return f(ptr, size);
        }

        void jokaSystemFree(void* ptr, Sz oldSize = 0, IStr file = __FILE__, Sz line = __LINE__) {}
    } else {
        private extern(C) pragma(mangle, "realloc") void* _stdc_realloc(void* ptr, size_t size);

        version (JokaMemoryStubs) {
            version (WebAssembly) {
                import parin.joka.warena;

                WasmArena __jokaMemoryArena;

                private void* __joka_stdc_realloc(void* ptr, size_t size, size_t oldSize) {
                    return __jokaMemoryArena.realloc(0, ptr, oldSize, size);
                }
            } else {
                ubyte[kilobyte] __jokaMemoryArenaData = void;
                Arena __jokaMemoryArena;

                private void* __joka_stdc_realloc(void* ptr, size_t size, size_t oldSize) {
                    if (__jokaMemoryArena.capacity == 0) __jokaMemoryArena.ready(__jokaMemoryArenaData);
                    return __jokaMemoryArena.realloc(0, ptr, oldSize, size);
                }
            }

            private extern(C) pragma(mangle, "realloc") void* _stdc_realloc(void* ptr, size_t size) {
                return __joka_stdc_realloc(ptr, size, 0);
            }

            private void* stdc_realloc(void* ptr, size_t size, size_t oldSize) {
                return __joka_stdc_realloc(ptr, size, oldSize);
            }
        } else {
            private extern(C) pragma(mangle, "malloc") void* _stdc_malloc(size_t size);
            private extern(C) pragma(mangle, "free") void _stdc_free(void* ptr);

            private void* stdc_realloc(void* ptr, size_t size, size_t oldSize) {
                if (ptr) {
                    if (size) {
                        return _stdc_realloc(ptr, size);
                    } else {
                        _stdc_free(ptr);
                        return null;
                    }
                } else if (size) {
                    return _stdc_malloc(size);
                }
                return null;
            }
        }

        /// Allocates a block of memory.
        void* jokaSystemMalloc(Sz size, IStr file = __FILE__, Sz line = __LINE__) {
            auto result = stdc_realloc(null, size, 0);
            static if (isTrackingMemory) { debug {
                if (result) {
                    _memoryTrackingState.table[result] = _MemoryTrackingStateMallocInfo(file, line, size, false);
                    _memoryTrackingState.totalBytes += size;
                }
            }}
            return result;
        }

        /// Reallocates a block of memory.
        void* jokaSystemRealloc(void* ptr, Sz size, Sz oldSize = 0, IStr file = __FILE__, Sz line = __LINE__) {
            if (ptr == null) return jokaSystemMalloc(size, file, line);
            if (size == 0) { jokaSystemFree(ptr, oldSize, file, line); return null; }
            void* result;
            static if (isTrackingMemory) { debug {
                if (auto mallocValue = ptr in _memoryTrackingState.table) {
                    auto oldInfoSize = mallocValue.size;
                    auto oldInfoCanIgnore = mallocValue.canIgnore;
                    result = stdc_realloc(ptr, size, oldSize);
                    if (result) {
                        if (ptr != result) _memoryTrackingState.table.remove(ptr);
                        _memoryTrackingState.table[result] = _MemoryTrackingStateMallocInfo(file, line, size, oldInfoCanIgnore);
                        _memoryTrackingState.totalBytes += size;
                        _memoryTrackingState.totalBytes -= oldInfoSize;
                    }
                } else {
                    assert(0, "Invalid free.");
                }
            }} else {
                result = stdc_realloc(ptr, size, oldSize);
            }
            return result;
        }

        /// Frees a block of memory.
        void jokaSystemFree(void* ptr, Sz oldSize = 0, IStr file = __FILE__, Sz line = __LINE__) {
            if (ptr == null) return;
            static if (isTrackingMemory) { debug {
                if (auto mallocValue = ptr in _memoryTrackingState.table) {
                    auto oldInfoSize = mallocValue.size;
                    stdc_realloc(ptr, 0, oldSize);
                    _memoryTrackingState.totalBytes -= oldInfoSize;
                    _memoryTrackingState.table.remove(ptr);
                } else {
                    assert(0, "Invalid free.");
                }
            }} else {
                stdc_realloc(ptr, 0, oldSize);
            }
        }
    }

    /// A realloc wrapper that uses the system allocator.
    void* jokaSystemReallocWrapper(void* allocatorState, Sz alignment, void* oldPtr, Sz oldSize, Sz newSize, IStr file, Sz line) {
        return jokaSystemRealloc(oldPtr, newSize, oldSize, file, line);
    }

    /// Allocates a block of memory.
    void* jokaMalloc(Sz size, IStr file = __FILE__, Sz line = __LINE__) {
        if (_memoryContext.reallocFunc == null) jokaRestoreDefaultAllocatorSetup(_memoryContext);
        return _memoryContext.malloc(0, size, file, line);
    }

    /// Reallocates a block of memory.
    void* jokaRealloc(void* ptr, Sz size, Sz oldSize = 0, IStr file = __FILE__, Sz line = __LINE__) {
        if (_memoryContext.reallocFunc == null) jokaRestoreDefaultAllocatorSetup(_memoryContext);
        return _memoryContext.realloc(0, ptr, oldSize, size, file, line);
    }

    /// Frees a block of memory.
    void jokaFree(void* ptr, Sz oldSize = 0, IStr file = __FILE__, Sz line = __LINE__) {
        if (_memoryContext.reallocFunc == null) jokaRestoreDefaultAllocatorSetup(_memoryContext);
        _memoryContext.free(0, ptr, oldSize, file, line);
    }

    // @--
    @trusted:

    /// Allocates memory for a value without initializing it.
    T* jokaMakeBlank(T)(IStr file = __FILE__, Sz line = __LINE__) {
        version (JokaMallocOnly) {
            static assert(0, "Templated single-allocation functions are disabled under `JokaMallocOnly`. Use `jokaMalloc` or containers.");
        }
        return cast(T*) jokaMalloc(T.sizeof, file, line);
    }

    /// Allocates memory for a value and initializes it.
    T* jokaMake(T)(IStr file = __FILE__, Sz line = __LINE__) {
        auto result = jokaMakeBlank!T(file, line);
        if (result) *result = T.init;
        return result;
    }

    /// Allocates memory for a value and initializes it.
    T* jokaMake(T)(const(T) value, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = jokaMakeBlank!T(file, line);
        if (result) *result = cast(T) value;
        return result;
    }

    /// Allocates a slice without initializing its elements.
    T[] jokaMakeSliceBlank(T)(Sz length, IStr file = __FILE__, Sz line = __LINE__) {
        static if (T.sizeof == 0) return [];
        if (length > Sz.max / T.sizeof) return [];
        auto result = (cast(T*) jokaMalloc(T.sizeof * length, file, line))[0 .. length];
        if (result.ptr) return result;
        return [];
    }

    /// Allocates a slice and initializes its elements.
    T[] jokaMakeSlice(T)(Sz length, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = jokaMakeSliceBlank!T(length, file, line);
        foreach (ref item; result) item = T.init;
        return result;
    }

    /// Allocates a slice and initializes its elements.
    T[] jokaMakeSlice(T)(Sz length, const(T) value, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = jokaMakeSliceBlank!T(length, file, line);
        foreach (ref item; result) item = value;
        return result;
    }

    /// Allocates a slice and initializes its elements.
    T[] jokaMakeSlice(T)(const(T)[] values, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = jokaMakeSliceBlank!T(values.length, file, line);
        if (result.ptr) jokaMemcpy(result.ptr, values.ptr, T.sizeof * values.length);
        return result;
    }

    // NOTE: The resize and joint functions below are kinda part of the "blank" functions.
    //   The first one will not initialize new memory, and the second one will zero new memory instead of default initializing it.
    //   Joint allocations work like that because it's harder to initialize them manually.
    //
    //   In theory, you would want maybe three versions,
    //   so `jokaResizeSlice`, `jokaResizeSliceBlank`, and `jokaResizeZero` for example,
    //   but that is starting to look ugly.
    //   I don't want to repeat the mistake that some libraries make where you have 20+ functions for basic stuff that you can do manually anyway.

    /// Resizes a slice, with the previous pointer getting freed.
    T[] jokaResizeSlice(T)(T* values, Sz length, Sz oldLength = 0, IStr file = __FILE__, Sz line = __LINE__) {
        static if (T.sizeof == 0) return [];
        if (length > Sz.max / T.sizeof) return [];
        if (oldLength > Sz.max / T.sizeof) return [];
        auto result = (cast(T*) jokaRealloc(values, T.sizeof * length, T.sizeof * oldLength, file, line))[0 .. length];
        if (result.ptr) return result;
        return [];
    }

    // NOTE: This function can be optimized by using only one `static foreach`.
    // NOTE: Ignore the theoretical ovelflows of this function.
    /// Allocates a struct's slice fields in a single contiguous block without initializing them.
    /// Free the entire block by freeing the first field's pointer.
    T jokaMakeJointBlank(T)(Sz* outTotalBytes, Sz[] lengths...) if (is(T == struct)) {
        enum commonAlignment = typeof(T.tupleof[0][0]).alignof;
        if (lengths.length != T.tupleof.length) assert(0, "Lengths count doesn't match member count.");

        Sz totalBytes;
        static foreach (i, member; T.tupleof) {
            static assert(
                is(typeof(member) : const(M)[], M) || isBufferContainerType!(typeof(member)),
                "Member `" ~ member.stringof ~ "` must be a slice or a buffer list.",
            );
            totalBytes = (totalBytes + (typeof(member[0]).alignof - 1)) & ~(typeof(member[0]).alignof - 1);
            totalBytes += typeof(member[0]).sizeof * lengths[i];
        }

        auto memory = cast(ubyte*) jokaMalloc(totalBytes);
        if (memory) {
            if (outTotalBytes) *outTotalBytes = totalBytes;
        } else {
            if (outTotalBytes) *outTotalBytes = 0;
            return T();
        }

        auto result = T();
        auto offset = cast(Sz) 0;
        static foreach (i, member; T.tupleof) {
            offset = (offset + (typeof(member[0]).alignof - 1)) & ~(typeof(member[0]).alignof - 1);
            static if (isBufferContainerType!(typeof(member))) {
                result.tupleof[i] = BufferList!(member.Item)(  (cast(typeof(member[0])*) (memory + offset))[0 .. lengths[i]]  );
            } else {
                result.tupleof[i] = (  cast(typeof(member[0])*) (memory + offset)  )[0 .. lengths[i]];
            }
            offset += typeof(member[0]).sizeof * lengths[i];
        }
        return result;
    }

    /// Allocates a struct's slice fields in a single contiguous block and initializes them to zero.
    /// Free the entire block by freeing the first field's pointer.
    T jokaMakeJoint(T)(Sz[] lengths...) if (is(T == struct)) {
        Sz totalBytes;
        auto result = jokaMakeJointBlank!T(&totalBytes, lengths);
        if (totalBytes) jokaMemset(result.tupleof[0].ptr, 0, totalBytes);
        return result;
    }

    /// A realloc wrapper that always returns null.
    void* nullAllocatorReallocWrapper(void* allocatorState, Sz alignment, void* oldPtr, Sz oldSize, Sz newSize, IStr file, Sz line) {
        return null;
    }

    /// Configures a memory context to use the null allocator.
    void jokaRestoreNullAllocatorSetup(ref MemoryContext context) {
        context.allocatorState = null;
        context.reallocFunc = &nullAllocatorReallocWrapper;
    }

    /// Configures a memory context to use the default allocator.
    void jokaRestoreDefaultAllocatorSetup(ref MemoryContext context) {
        context.allocatorState = null;
        context.reallocFunc = cast(AllocatorReallocFunc) &jokaSystemReallocWrapper;
    }

    /// Sets a memory context to the global context if it has no realloc function.
    void jokaEnsureCapture(ref MemoryContext capture) {
        if (capture.reallocFunc != null) return;
        if (_memoryContext.reallocFunc == null) jokaRestoreDefaultAllocatorSetup(_memoryContext);
        capture = _memoryContext;
    }

    /// Marks an allocation as ignored by the memory tracker.
    auto ignoreLeak(T)(T ptr) {
        static if (__traits(hasMember, T, "ignoreLeak")) {
            return ptr.ignoreLeak();
        } else static if (is(T : const(A)[], A)) {
            static if (isTrackingMemory) {
                if (auto mallocValue = ptr.ptr in _memoryTrackingState.table) {
                    mallocValue.canIgnore = true;
                }
            }
            return ptr;
        } else static if (is(T : const(void)*)) {
            static if (isTrackingMemory) {
                if (auto mallocValue = ptr in _memoryTrackingState.table) {
                    mallocValue.canIgnore = true;
                }
            }
            return ptr;
        } else {
            static assert(0, "Type doesn't implement the `ignoreLeak` function.");
        }
    }
}

/// Returns a summary of memory leaks and invalid frees detected by the memory tracker.
@trusted nothrow @nogc
IStr memoryTrackingInfo() {
    static IStr infoBuffer;

    static if (isTrackingMemory) { debug {
        auto finalLength = _memoryTrackingState.table.length;
        foreach (_, value; _memoryTrackingState.table) {
            if (value.canIgnore) finalLength -= 1;
        }

        infoBuffer.length = 0;
        infoBuffer ~= "Leak Count: {} (ignored {}) (total {} bytes)\n".fmt(
            finalLength,
            _memoryTrackingState.table.length - finalLength,
            _memoryTrackingState.totalBytes,
        );
        foreach (_, value; _memoryTrackingState.table) {
            infoBuffer ~= fmt("  {}:{}: leaks {} bytes\n", value.file, value.line, value.size);
        }
        return infoBuffer;
    }} else {
        return "No memory tracking data available in release or BetterC builds.\n";
    }
}

// Joint allocation test.
unittest {
    // First Jai example.
    static struct Vector2 { float x, y; }
    static struct Vector3 { float x, y, z; }
    static struct Mesh {
        char[] name;
        Vector3[] positions;
        int[] indices;
        Vector2[] uvs;

        // @--
        nothrow:

        void* ptr() {
            return this.tupleof[0].ptr;
        }

        void free() {
            jokaFree(ptr);
            this = Mesh();
        }
    }

    auto mesh = jokaMakeJoint!Mesh(64, 24, 36, 24);

    assert(mesh.name.length == 64);
    assert(mesh.positions.length == 24);
    assert(mesh.indices.length == 36);
    assert(mesh.uvs.length == 24);

    assert(mesh.name[0] == '\0');
    assert(mesh.name[$ - 1] == '\0');
    assert(mesh.positions[0] == Vector3(0, 0, 0));
    assert(mesh.positions[$ - 1] == Vector3(0, 0, 0));
    assert(mesh.indices[0] == 0);
    assert(mesh.indices[$ - 1] == 0);
    assert(mesh.uvs[0] == Vector2(0, 0));
    assert(mesh.uvs[$ - 1] == Vector2(0, 0));
    mesh.free();

    // Second Jai example.
    static struct PartyMemberInfo {
        BStr className;
        BStr characterName;

        // @--
        nothrow:

        void* ptr() {
            return this.tupleof[0].ptr;
        }

        void free() {
            jokaFree(ptr);
            this = PartyMemberInfo();
        }
    }
    static struct PartyMember {
        PartyMemberInfo info;
        int healthMax = 100;
        int currentLevel = 1;

        // @--
        nothrow:

        void free() {
            info.free();
            this = PartyMember();
        }
    }

    auto partyMember = PartyMember(jokaMakeJoint!PartyMemberInfo(32, 64));

    assert(partyMember.info.characterName.length == 0);
    assert(partyMember.info.characterName.capacity == 64);
    assert(partyMember.info.characterName.append("Harold") == false);
    assert(partyMember.info.characterName[] == "Harold");

    assert(partyMember.info.className.length == 0);
    assert(partyMember.info.className.capacity == 32);
    assert(partyMember.info.className.append("Hero") == false);
    assert(partyMember.info.className[] == "Hero");
    partyMember.free();
}

// --- Containers

/// Formats a string using a list and returns the resulting formatted string.
/// The list is cleared before writing if `canAppend` is false.
/// For details on formatting behavior, see the `fmtIntoBufferWithStrs` function in the `ascii` module.
IStr fmtIntoList(S = LStr, A...)(ref S list, bool canAppend, InterpolationHeader header, A args, InterpolationFooter footer) {
    mixin interpolationFmtParts!A;
    mixin("return fmtIntoList!S(list, canAppend, fmtStr,", fmtArgs, ");");
}

/// Prints formatted text to the given buffer.
/// For details on formatting, see the `fmtIntoBuffer` function.
IStr sprintf(S = LStr, A...)(ref S buffer, InterpolationHeader header, A args, InterpolationFooter footer) {
    mixin interpolationFmtParts!A;
    mixin("return sprintf(buffer, fmtStr,", fmtArgs, ");");
}

// @--
@safe nothrow @nogc:

/// The default list capacity. It is also the smallest list capacity.
enum defaultListCapacity = 8;

alias LStr       = List!char;           /// A dynamic string of chars.
alias BStr       = BufferList!char;     /// A dynamic string of chars backed by external memory.
alias FStr(Sz N) = FixedList!(char, N); /// A dynamic string of chars allocated on the stack.

/// A dynamic array.
struct List(T) {
    enum isBasicContainer  = true;
    enum isBufferContainer = false;
    enum hasFixedCapacity  = false;
    alias Item = T;
    alias Data = T[];

    T[] items;
    Sz capacity;
    MemoryContext capture;
    bool canIgnoreLeak;

    // @--
    @safe nothrow @nogc:

    this(MemoryContext capture, const(T)[] args...) {
        this.capture = capture;
        append(args);
    }

    this(const(T)[] args...) {
        this(_memoryContext, args);
    }

    @trusted
    bool appendBlank(IStr file = __FILE__, Sz line = __LINE__) {
        Sz newLength = length + 1;
        if (newLength > capacity) {
            jokaEnsureCapture(capture);
            auto targetCapacity = findListCapacityFastAndAssumeOneAddedItemInLength(newLength, capacity);
            auto rawPtr = capture.realloc(0, items.ptr, capacity * T.sizeof, targetCapacity * T.sizeof, file, line); // NOTE: Ignore the theoretical ovelflows.
            if (rawPtr == null) return true;
            static if (isTrackingMemory) {
                if (canIgnoreLeak) rawPtr.ignoreLeak(); // TODO: This might be an issue with custom allocators? Think about it later.
            }
            capacity = targetCapacity;
            items = (cast(T*) rawPtr)[0 .. newLength];
        } else {
            items = items.ptr[0 .. newLength];
        }
        return false;
    }

    @trusted
    bool append(const(T)[] args...) {
        return appendSource(__FILE__, __LINE__, args);
    }

    // NOTE: There is no good reason here for args having a default value, but I keep it for reference.
    @trusted
    bool appendSource(IStr file = __FILE__, Sz line = __LINE__, const(T)[] args = []...) {
        auto oldLength = length;
        // NOTE: Resizing can move the list, so `args` has to be found again if it's a part of it.
        auto isPart = args.ptr >= items.ptr && args.ptr < items.ptr + length;
        Pd partStart = isPart ? args.ptr - items.ptr : 0;
        if (resizeBlank(length + args.length, file, line)) return true;
        if (length != oldLength) jokaMemcpy(items.ptr + oldLength, isPart ? items.ptr + partStart : args.ptr, args.length * T.sizeof);
        return false;
    }

    @trusted
    bool push(const(T) arg, IStr file = __FILE__, Sz line = __LINE__) {
        if (appendBlank(file, line)) return true;
        items.ptr[items.length - 1] = cast(T) arg;
        return false;
    }

    @trusted @nogc
    void remove(Sz i) {
        if (i >= items.length) return;
        items.ptr[i] = items.ptr[items.length - 1];
        items = items.ptr[0 .. items.length - 1];
    }

    void removeShift(Sz i) {
        if (i >= length) return;
        foreach (j; i .. length - 1) items[j] = items[j + 1];
        items = items[0 .. $ - 1];
    }

    @trusted @nogc
    void pop() {
        if (length) items = items.ptr[0 .. items.length - 1];
    }

    void popFront() {
        if (length) removeShift(0);
    }

    @trusted
    bool reserve(Sz newCapacity, IStr file = __FILE__, Sz line = __LINE__) {
        auto targetCapacity = findListCapacity(newCapacity, capacity);
        if (targetCapacity > capacity) {
            jokaEnsureCapture(capture);
            auto rawPtr = capture.realloc(0, items.ptr, capacity * T.sizeof, targetCapacity * T.sizeof, file, line);
            if (rawPtr == null) return true;
            static if (isTrackingMemory) {
                if (canIgnoreLeak) rawPtr.ignoreLeak();
            }
            capacity = targetCapacity;
            items = (cast(T*) rawPtr)[0 .. length];
        }
        return false;
    }

    @trusted
    bool resizeBlank(Sz newLength, IStr file = __FILE__, Sz line = __LINE__) {
        if (newLength <= length) {
            items = items[0 .. newLength];
        } else {
            if (reserve(newLength, file, line)) return true;
            items = items.ptr[0 .. newLength];
        }
        return false;
    }

    bool resize(Sz newLength, IStr file = __FILE__, Sz line = __LINE__) {
        auto oldLength = length;
        if (resizeBlank(newLength, file, line)) return true;
        if (length > oldLength) {
            foreach (i; 0 .. length - oldLength) items[$ - i - 1] = T.init;
        }
        return false;
    }

    @trusted @nogc
    void fill(const(T) value) {
        foreach (ref item; items) item = cast(T) value;
    }

    void clear() {
        items = items[0 .. 0];
    }

    @trusted
    void free(IStr file = __FILE__, Sz line = __LINE__) {
        jokaEnsureCapture(capture);
        capture.free(0, items.ptr, capacity * T.sizeof, file, line);
        items = null;
        capacity = 0;
        canIgnoreLeak = false;
    }

    void ignoreLeak() {
        canIgnoreLeak = true;
        items.ignoreLeak();
    }

    IStr toStr() {
        static if (is(T == char)) {
            return items;
        } else {
            return typeof(items).stringof;
        }
    }

    alias toString = toStr;

    // NOTE: This is the `sliceOps` mixin. It was replaced with this to make compile-times faster.
    //   Original: mixin sliceOps!(List!T, T);
    // @--
    @trusted nothrow @nogc pragma(inline, true):

    Sz length() {
        return items.length;
    }

    T* ptr() {
        return items.ptr;
    }

    bool isEmpty() {
        return length == 0;
    }

    T[] opSlice(Sz dim)(Sz i, Sz j) {
        return items[i .. j];
    }

    T[] opIndex() {
        return items[];
    }

    T[] opIndex(T[] slice) {
        return slice;
    }

    ref T opIndex(Sz i) {
        return items[i];
    }

    void opIndexAssign(const(T) rhs) {
        foreach(ref item; items) item = cast(T) rhs;
    }

    void opIndexAssign(const(T) rhs, Sz i) {
        items[i] = cast(T) rhs;
    }

    void opIndexOpAssign(const(char)[] op)(const(T) rhs, Sz i) {
        mixin("items[i]", op, "= cast(T) rhs;");
    }

    Sz opDollar(Sz dim)() {
        return items.length;
    }
}

// The API is almost 1-1 with `List` to make meta programming easier.
/// A dynamic array that uses external memory provided at runtime.
struct BufferList(T) {
    enum isBasicContainer  = true;
    enum isBufferContainer = true;
    enum hasFixedCapacity  = true;
    alias Item = T;
    alias Data = T[];

    T[] data;
    Sz length;

    bool growCapacity(C)(ref C arena) {
        return resizeCapacity(arena, findListCapacityFastAndAssumeOneAddedItemInLength(data.length + 1, data.length));
    }

    @trusted
    bool resizeCapacity(C)(ref C arena, Sz newCapacity) {
        auto newData = arena.resizeSlice(data.ptr, data.length, newCapacity);
        if (newData.ptr) {
            data = newData;
            if (length > newData.length) length = newData.length;
            return false;
        }
        return true;
    }

    @trusted nothrow @nogc
    bool resizeCapacity(T[] newRawPureData) {
        if (newRawPureData.ptr) {
            if (data.length <= newRawPureData.length) {
                jokaMemcpy(newRawPureData.ptr, data.ptr, T.sizeof * data.length);
            } else {
                jokaMemcpy(newRawPureData.ptr, data.ptr, T.sizeof * newRawPureData.length);
            }
            data = newRawPureData;
            if (length > newRawPureData.length) length = newRawPureData.length;
            return false;
        }
        return true;
    }

    // @--
    @safe nothrow @nogc:

    this(T[] data, const(T)[] args...) {
        this.data = data;
        append(args);
    }

    @trusted
    bool appendBlank(IStr file = __FILE__, Sz line = __LINE__) {
        if (length >= capacity) return true;
        length += 1;
        return false;
    }

    @trusted
    bool append(const(T)[] args...) {
        if (length + args.length > capacity) return true;
        if (args.length == 0) return false;
        jokaMemcpy(ptr + length, args.ptr, args.length * T.sizeof);
        length += args.length;
        return false;
    }

    @trusted
    bool appendSource(IStr file = __FILE__, Sz line = __LINE__, const(T)[] args = []...) {
        return append(args);
    }

    @trusted
    bool push(const(T) arg, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = appendBlank(file, line);
        if (!result) data.ptr[length - 1] = cast(T) arg;
        return result;
    }

    @trusted
    void remove(Sz i) {
        if (i >= items.length) return;
        items.ptr[i] = items.ptr[items.length - 1];
        length -= 1;
    }

    void removeShift(Sz i) {
        if (i >= length) return;
        foreach (j; i .. items.length - 1) items[j] = items[j + 1];
        length -= 1;
    }

    void pop() {
        if (length) length -= 1;
    }

    void popFront() {
        if (length) removeShift(0);
    }

    void reserve(Sz newCapacity, IStr file = __FILE__, Sz line = __LINE__) {}

    bool resizeBlank(Sz newLength, IStr file = __FILE__, Sz line = __LINE__) {
        if (newLength > capacity) return true;
        length = newLength;
        return false;
    }

    bool resize(Sz newLength, IStr file = __FILE__, Sz line = __LINE__) {
        auto oldLength = length;
        if (resizeBlank(newLength)) return true;
        if (length > oldLength) {
            foreach (i; 0 .. length - oldLength) items[$ - i - 1] = T.init;
        }
        return false;
    }

    @trusted
    void fill(const(T) value) {
        foreach (ref item; items) item = cast(T) value;
    }

    void clear() {
        length = 0;
    }

    IStr toStr() {
        static if (is(T == char)) {
            return items;
        } else {
            return typeof(data).stringof;
        }
    }

    alias toString = toStr;

    void free(IStr file = __FILE__, Sz line = __LINE__) {}
    void ignoreLeak() {}
    MemoryContext capture() { return MemoryContext(); }
    void capture(MemoryContext value) {}

    // NOTE: This is the `sliceOps` mixin. It was replaced with this to make compile-times faster.
    //   Original: mixin sliceOps!(BufferList!T, T);
    // @--
    @trusted nothrow @nogc pragma(inline, true):

    T[] items() {
        return data.ptr[0 .. length];
    }

    T* ptr() {
        return data.ptr;
    }

    bool isEmpty() {
        return length == 0;
    }

    Sz capacity() {
        return data.length;
    }

    T[] opSlice(Sz dim)(Sz i, Sz j) {
        return items[i .. j];
    }

    T[] opIndex() {
        return items[];
    }

    T[] opIndex(T[] slice) {
        return slice;
    }

    ref T opIndex(Sz i) {
        return items[i];
    }

    void opIndexAssign(const(T) rhs) {
        foreach (ref item; items) item = cast(T) rhs;
    }

    void opIndexAssign(const(T) rhs, Sz i) {
        items[i] = cast(T) rhs;
    }

    void opIndexOpAssign(const(char)[] op)(const(T) rhs, Sz i) {
        mixin("items[i]", op, "= cast(T) rhs;");
    }

    Sz opDollar(Sz dim)() {
        return items.length;
    }
}

// This is just a copy-paste of `BufferList`, but with a static array.
// Could make both use one type, but I think it's OK to repeat code here.
// Keeps things simple and easy to read.
/// A dynamic array allocated on the stack.
struct FixedList(T, Sz N) {
    enum isBasicContainer  = true;
    enum isBufferContainer = false;
    enum hasFixedCapacity  = true;
    alias Item = T;
    alias Data = StaticArray!(T, N);

    StaticArray!(T, N) data;
    Sz length;

    // @--
    @safe nothrow @nogc:

    this(const(T)[] args...) {
        append(args);
    }

    enum capacity = N;

    @trusted
    bool appendBlank(IStr file = __FILE__, Sz line = __LINE__) {
        if (length >= capacity) return true;
        length += 1;
        return false;
    }

    @trusted
    bool append(const(T)[] args...) {
        if (length + args.length > capacity) return true;
        if (args.length == 0) return false;
        jokaMemcpy(ptr + length, args.ptr, args.length * T.sizeof);
        length += args.length;
        return false;
    }

    @trusted
    bool appendSource(IStr file = __FILE__, Sz line = __LINE__, const(T)[] args = []...) {
        return append(args);
    }

    @trusted
    bool push(const(T) arg, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = appendBlank(file, line);
        if (!result) data.ptr[length - 1] = cast(T) arg;
        return result;
    }

    @trusted
    void remove(Sz i) {
        if (i >= items.length) return;
        items.ptr[i] = items.ptr[items.length - 1];
        length -= 1;
    }

    void removeShift(Sz i) {
        if (i >= length) return;
        foreach (j; i .. items.length - 1) items[j] = items[j + 1];
        length -= 1;
    }

    void pop() {
        if (length) length -= 1;
    }

    void popFront() {
        if (length) removeShift(0);
    }

    void reserve(Sz newCapacity, IStr file = __FILE__, Sz line = __LINE__) {}

    bool resizeBlank(Sz newLength, IStr file = __FILE__, Sz line = __LINE__) {
        if (newLength > capacity) return true;
        length = newLength;
        return false;
    }

    bool resize(Sz newLength, IStr file = __FILE__, Sz line = __LINE__) {
        auto oldLength = length;
        if (resizeBlank(newLength)) return true;
        if (length > oldLength) {
            foreach (i; 0 .. length - oldLength) items[$ - i - 1] = T.init;
        }
        return false;
    }

    @trusted
    void fill(const(T) value) {
        foreach (ref item; items) item = cast(T) value;
    }

    void clear() {
        length = 0;
    }

    IStr toStr() {
        static if (is(T == char)) {
            return items;
        } else {
            return typeof(items()).stringof;
        }
    }

    alias toString = toStr;

    void free(IStr file = __FILE__, Sz line = __LINE__) {}
    void ignoreLeak() {}
    MemoryContext capture() { return MemoryContext(); }
    void capture(MemoryContext value) {}

    // NOTE: This is the `sliceOps` mixin. It was replaced with this to make compile-times faster.
    //   Original: mixin sliceOps!(FixedList!(T, N), T);
    // @--
    @trusted nothrow @nogc pragma(inline, true):

    T[] items() {
        return data.ptr[0 .. length];
    }

    T* ptr() {
        return data.ptr;
    }

    bool isEmpty() {
        return length == 0;
    }

    T[] opSlice(Sz dim)(Sz i, Sz j) {
        return items[i .. j];
    }

    T[] opIndex() {
        return items[];
    }

    T[] opIndex(T[] slice) {
        return slice;
    }

    ref T opIndex(Sz i) {
        return items[i];
    }

    void opIndexAssign(const(T) rhs) {
        foreach (ref item; items) item = cast(T) rhs;
    }

    void opIndexAssign(const(T) rhs, Sz i) {
        items[i] = cast(T) rhs;
    }

    void opIndexOpAssign(const(char)[] op)(const(T) rhs, Sz i) {
        mixin("items[i]", op, "= cast(T) rhs;");
    }

    Sz opDollar(Sz dim)() {
        return items.length;
    }
}

/// An item of a sparse array.
struct SparseListItem(T) {
    alias Item = T;
    Item value;
    bool flag;
}

/// A dynamic sparse array.
struct SparseList(T, D = List!(SparseListItem!T)) if (isSparseContainerPartsValid!(T, D)) {
    enum isBasicContainer  = false;
    enum isBufferContainer = false;
    enum hasFixedCapacity  = D.hasFixedCapacity;
    alias Item = D.Item;
    alias Data = D;

    D data;
    Sz hotIndex;
    Sz openIndex;
    Sz length;

    // @--
    @safe nothrow @nogc:

    this(MemoryContext capture, const(T)[] args...) {
        data.capture = capture;
        append(args);
    }

    this(const(T)[] args...) {
        this(_memoryContext, args);
    }

    Sz capacity() {
        return data.capacity;
    }

    bool isEmpty() {
        return length == 0;
    }

    bool has(Sz i) {
        return i < data.length && data[i].flag;
    }

    ref T hotItem() {
        return opIndex(hotIndex);
    }

    @trusted
    bool append(const(T)[] args...) {
        foreach (arg; args) {
            if (openIndex == data.length) {
                auto result = data.push(Item(cast(T) arg, true));
                if (result) return true;
                hotIndex = openIndex;
                openIndex = data.length;
                length += 1;
            } else {
                auto isFull = true;
                foreach (i; openIndex .. data.length) {
                    if (!data[i].flag) {
                        data[i] = Item(cast(T) arg, true);
                        hotIndex = i;
                        openIndex = i;
                        isFull = false;
                        break;
                    }
                }
                if (isFull) {
                    auto result = data.push(Item(cast(T) arg, true));
                    if (result) return true;
                    hotIndex = data.length - 1;
                    openIndex = data.length;
                }
                length += 1;
            }
        }
        return false;
    }

    @trusted
    bool appendSource(IStr file = __FILE__, Sz line = __LINE__, const(T)[] args = []...) {
        foreach (arg; args) {
            if (openIndex == data.length) {
                auto result = data.push(Item(cast(T) arg, true), file, line);
                if (result) return true;
                hotIndex = openIndex;
                openIndex = data.length;
                length += 1;
            } else {
                auto isFull = true;
                foreach (i; openIndex .. data.length) {
                    if (!data[i].flag) {
                        data[i] = Item(cast(T) arg, true);
                        hotIndex = i;
                        openIndex = i;
                        isFull = false;
                        break;
                    }
                }
                if (isFull) {
                    auto result = data.push(Item(cast(T) arg, true), file, line);
                    if (result) return true;
                    hotIndex = data.length - 1;
                    openIndex = data.length;
                }
                length += 1;
            }
        }
        return false;
    }

    @trusted
    bool push(const(T) arg, IStr file = __FILE__, Sz line = __LINE__) {
        return appendSource(file, line, arg);
    }

    void remove(Sz i) {
        if (!has(i)) assert(0, indexErrorMessage(i));
        data[i].flag = false;
        hotIndex = i;
        if (i < openIndex) openIndex = i;
        length -= 1;
    }

    void reserve(Sz capacity, IStr file = __FILE__, Sz line = __LINE__) {
        data.reserve(capacity, file, line);
    }

    void clear() {
        data.clear();
        hotIndex = 0;
        openIndex = 0;
        length = 0;
    }

    void free(IStr file = __FILE__, Sz line = __LINE__) {
        data.free(file, line);
        hotIndex = 0;
        openIndex = 0;
        length = 0;
    }

    void ignoreLeak() {
        data.ignoreLeak();
    }

    auto ids() {
        static struct Range {
            Item[] items;
            Sz id;

            // @--
            @safe nothrow @nogc:

            bool empty() {
                return id == items.length;
            }

            Sz front() {
                return id;
            }

            void popFront() {
                id += 1;
                while (id != items.length && !items[id].flag) id += 1;
            }
        }

        Sz id = 0;
        while (id < data.length && !data[id].flag) id += 1;
        return Range(data.items, id);
    }

    auto items() {
        static struct Range {
            Item[] items;
            Sz id;

            // @--
            @safe nothrow @nogc:

            bool empty() {
                return id == items.length;
            }

            ref T front() {
                return items[id].value;
            }

            void popFront() {
                id += 1;
                while (id != items.length && !items[id].flag) id += 1;
            }
        }

        Sz id = 0;
        while (id < data.length && !data[id].flag) id += 1;
        return Range(data.items, id);
    }

    // @--
    @trusted @nogc:

    ref T opIndex(Sz i) {
        if (!has(i)) assert(0, indexErrorMessage(i));
        return data[i].value;
    }

    void opIndexAssign(const(T) rhs, Sz i) {
        if (!has(i)) assert(0, indexErrorMessage(i));
        data[i].value = cast(T) rhs;
    }

    void opIndexOpAssign(IStr op)(const(T) rhs, Sz i) {
        if (!has(i)) assert(0, indexErrorMessage(i));
        mixin("data[i].value", op, "= cast(T) rhs;");
    }
}

/// A dynamic generational array.
struct GenList(T, D = SparseList!T, G = List!Gen) if (isGenContainerPartsValid!(T, D, G)) {
    enum isBasicContainer  = false;
    enum isBufferContainer = false;
    enum hasFixedCapacity  = D.hasFixedCapacity;
    alias Item = D.Item;
    alias Data = D;

    D data;
    G generations;

    // @--
    @safe nothrow @nogc:

    this(MemoryContext capture) {
        data.data.capture = capture;
        generations.capture = capture;
    }

    Sz length() {
        return data.length;
    }

    Sz capacity() {
        return data.capacity;
    }

    bool isEmpty() {
        return length == 0;
    }

    bool has(GenIndex i) {
        return data.has(i.value) && generations[i.value] == i.generation;
    }

    GenIndex append(const(T) arg, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = data.push(arg, file, line);
        if (result) return GenIndex.invalidIndex;
        if (generations.resize(data.data.length, file, line)) return GenIndex.invalidIndex;
        return GenIndex(data.hotIndex, generations[data.hotIndex]);
    }

    alias push = append;

    void remove(GenIndex i) {
        if (!has(i)) assert(0, genIndexErrorMessage(i.value, i.generation));
        data.remove(i.value);
        generations[data.hotIndex] = (generations[data.hotIndex] + 1) % GenIndex.invalidData;
    }

    void reserve(Sz capacity, IStr file = __FILE__, Sz line = __LINE__) {
        data.reserve(capacity, file, line);
        generations.reserve(capacity, file, line);
    }

    void clear() {
        foreach (id; ids) remove(id);
    }

    void clearAndResetGenerations() {
        data.clear();
        generations.clear();
    }

    void free(IStr file = __FILE__, Sz line = __LINE__) {
        data.free(file, line);
        generations.free(file, line);
    }

    void ignoreLeak() {
        data.ignoreLeak();
        generations.ignoreLeak();
    }

    auto ids() {
        static struct Range {
            Gen[] generations;
            Item[] items;
            Gen id;

            // @--
            @safe nothrow @nogc:

            bool empty() {
                return id == items.length;
            }

            GenIndex front() {
                return GenIndex(id, generations[id]);
            }

            void popFront() {
                id += 1;
                while (id != items.length && !items[id].flag) id += 1;
            }
        }

        Gen id = 0;
        while (id < data.data.length && !data.data[id].flag) id += 1;
        return Range(generations.items, data.data.items, id);
    }

    auto items() {
        static struct Range {
            Gen[] generations;
            Item[] items;
            Gen id;

            // @--
            @safe nothrow @nogc:

            bool empty() {
                return id == items.length;
            }

            ref T front() {
                return items[id].value;
            }

            void popFront() {
                id += 1;
                while (id != items.length && !items[id].flag) id += 1;
            }
        }

        Gen id = 0;
        while (id < data.data.length && !data.data[id].flag) id += 1;
        return Range(generations.items, data.data.items, id);
    }

    // @--
    @trusted @nogc:

    ref T opIndex(GenIndex i) {
        if (!has(i)) assert(0, genIndexErrorMessage(i.value, i.generation));
        return data[i.value];
    }

    void opIndexAssign(const(T) rhs, GenIndex i) {
        if (!has(i)) assert(0, genIndexErrorMessage(i.value, i.generation));
        data[i.value] = cast(T) rhs;
    }

    void opIndexOpAssign(IStr op)(const(T) rhs, GenIndex i) {
        if (!has(i)) assert(0, genIndexErrorMessage(i.value, i.generation));
        mixin("data[i.value]", op, "= cast(T) rhs;");
    }
}

/// A dynamic bit array.
struct GBitList(T, D = List!T) if (__traits(isUnsigned, T)) {
    enum isBasicContainer  = false;
    enum isBufferContainer = false;
    enum hasFixedCapacity  = D.hasFixedCapacity;
    alias Item = D.Item;
    alias Data = D;

    D buckets;
    Sz length;

    enum zero            = cast(Item) 0;
    enum one             = cast(Item) 1;
    enum bucketCapacity  = cast(Sz) (Item.sizeof * 8);
    enum bucketIndexMask = bucketCapacity - 1;

    enum bucketShiftAmount = () {
        auto value = bucketCapacity;
        auto shift = zero;
        while (value > one) {
            value >>= one;
            shift += one;
        }
        return shift;
    }();

    // @--
    @safe nothrow @nogc:

    this(MemoryContext capture) {
        buckets.capture = capture;
    }

    Sz capacity() {
        return cast(Sz) (buckets.length * bucketCapacity);
    }

    bool isEmpty() {
        return length == 0;
    }

    bool append(const(bool)[] args...) {
        foreach (arg; args) {
            if (push(arg)) return true;
        }
        return false;
    }

    bool appendSource(IStr file = __FILE__, Sz line = __LINE__, const(bool)[] args = []...) {
        foreach (arg; args) {
            if (push(arg, file, line)) return true;
        }
        return false;
    }

    bool push(const(bool) arg, IStr file = __FILE__, Sz line = __LINE__) {
        if (length >= capacity) {
            if (buckets.push(zero, file, line)) return true;
        }
        length += 1;
        opIndexAssign(arg, length - 1);
        return false;
    }

    void remove(Sz i) {
        opIndexAssign(opIndex(length - 1), i);
        length -= 1;
    }

    void removeShift(Sz i) {
        if (i >= length) return;
        foreach (j; i .. length - 1) {
            opIndexAssign(opIndex(j + 1), j);
        }
        length -= 1;
    }

    void pop() {
        if (length) length -= 1;
    }

    void popFront() {
        if (length) removeShift(0);
    }

    bool reserve(Sz newCapacity, IStr file = __FILE__, Sz line = __LINE__) {
        return buckets.reserve(newCapacity, file, line);
    }

    /* TODO: Too lazy to add.
    bool resizeBlank(Sz newLength, IStr file = __FILE__, Sz line = __LINE__) {
    bool resize(Sz newLength, IStr file = __FILE__, Sz line = __LINE__) {
    */

    void fill(const(bool) value) {
        foreach (i; 0 .. length) opIndexAssign(value, i);
    }

    @trusted @nogc
    void clear() {
        if (buckets.ptr) {
            // NOTE: This is a thing because you might care about the bits.
            jokaMemset(buckets.ptr, 0, buckets.capacity * buckets.Item.sizeof);
        }
        buckets.clear();
        length = 0;
    }

    void free(IStr file = __FILE__, Sz line = __LINE__) {
        buckets.free(file, line);
        length = 0;
    }

    void ignoreLeak() {
        buckets.ignoreLeak();
    }

    // @--
    @trusted:

    bool opIndex(Sz i) {
        if (i >= length) assert(0, indexErrorMessage(i));
        return (buckets[i >> bucketShiftAmount] >> (i & bucketIndexMask)) & one;
    }

    void opIndexAssign(const(bool) rhs, Sz i) {
        if (i >= length) assert(0, indexErrorMessage(i));
        auto mask = cast(T) (one << (i & bucketIndexMask));
        if (rhs) {
            buckets[i >> bucketShiftAmount] |= mask;
        } else {
            buckets[i >> bucketShiftAmount] &= cast(T) ~mask;
        }
    }
}

/// The common bit array type.
alias BitList = GBitList!BitSetCommonDataType;

/// A dynamic 2D array.
struct Grid(T, D = List!T) if (isBasicContainerType!D) {
    enum isBasicContainer  = false;
    enum isBufferContainer = false;
    enum hasFixedCapacity  = D.hasFixedCapacity;
    alias Item = D.Item;
    alias Data = D;

    D tiles;
    Sz rowCount;
    Sz colCount;

    // @--
    @safe nothrow @nogc:

    this(MemoryContext capture) {
        tiles.capture = capture;
    }

    this(Sz rowCount, Sz colCount, T value = T.init, IStr file = __FILE__, Sz line = __LINE__) {
        resizeBlank(rowCount, colCount, file, line);
        fill(value);
    }

    this(MemoryContext capture, Sz rowCount, Sz colCount, T value = T.init, IStr file = __FILE__, Sz line = __LINE__) {
        tiles.capture = capture;
        resizeBlank(rowCount, colCount, file, line);
        fill(value);
    }

    @trusted nothrow @nogc pragma(inline, true) {
        Sz length() {
            return tiles.length;
        }

        T* ptr() {
            return tiles.ptr;
        }

        Sz capacity() {
            return tiles.capacity;
        }

        bool has(Sz row, Sz col) {
            return row < rowCount && col < colCount;
        }

        bool isEmpty() {
            return tiles.isEmpty;
        }

        T[] opIndex() {
            return tiles[0 .. length];
        }

        // NOTE: A normal assert is used here because it might make things faster in release builds.
        //   A grid is just a basic 1D array, so the cost of a bug is not that high in my opinion.
        ref T opIndex(Sz row, Sz col) {
            assert(has(row, col), gridIndexErrorMessage(row, col));
            return tiles[findGridIndex(row, col, colCount)];
        }

        void opIndexAssign(T rhs) {
            foreach (ref tile; tiles) tile = rhs;
        }

        void opIndexAssign(const(T) rhs, Sz row, Sz col) {
            assert(has(row, col), gridIndexErrorMessage(row, col));
            tiles[findGridIndex(row, col, colCount)] = cast(T) rhs;
        }

        void opIndexOpAssign(IStr op)(const(T) rhs, Sz row, Sz col) {
            assert(has(row, col), gridIndexErrorMessage(row, col));
            mixin("tiles[findGridIndex(row, col, colCount)]", op, "= cast(T) rhs;");
        }

        Sz opDollar(Sz dim)() {
            static if (dim == 0) {
                return rowCount;
            } else static if (dim == 1) {
                return colCount;
            } else {
                static assert(0, "WTF!");
            }
        }
    }

    void reserve(Sz newCapacity, IStr file = __FILE__, Sz line = __LINE__) {
        tiles.reserve(newCapacity, file, line);
    }

    bool resizeBlank(Sz newRowCount, Sz newColCount, IStr file = __FILE__, Sz line = __LINE__) {
        if (tiles.resizeBlank(newRowCount * newColCount, file, line)) return true;
        rowCount = newRowCount;
        colCount = newColCount;
        return false;
    }

    bool resize(Sz newRowCount, Sz newColCount, IStr file = __FILE__, Sz line = __LINE__) {
        if (resizeBlank(newRowCount, newColCount, file, line)) return true;
        tiles.fill(T.init);
        return false;
    }

    void fill(T value) {
        tiles.fill(value);
    }

    void clear() {
        tiles.clear();
        rowCount = 0;
        colCount = 0;
    }

    void free(IStr file = __FILE__, Sz line = __LINE__) {
        tiles.free(file, line);
        rowCount = 0;
        colCount = 0;
    }

    void ignoreLeak() {
        tiles.ignoreLeak();
    }
}

/// A static arena allocator.
struct Arena {
    ubyte* data;
    Sz capacity;
    Sz offset;
    Sz checkpointOffset;
    Sz previousOffset;
    void* lastPtr;
    // Extra data for users of this type.
    Arena* next;

    // @--
    @trusted nothrow @nogc:

    this(ubyte* data, Sz capacity) {
        ready(data, capacity);
    }

    this(ubyte[] data) {
        ready(data);
    }

    void ready(ubyte* newData, Sz newCapacity) {
        data = newData;
        capacity = newCapacity;
        offset = 0;
        checkpointOffset = 0;
        previousOffset = 0;
        lastPtr = null;
        next = null;
    }

    void ready(ubyte[] newData) {
        ready(newData.ptr, newData.length);
    }

    // NOTE: The file and line arguments are here for metraprogramming reasons. It keeps the API of arena types the same.

    void* malloc(Sz alignment, Sz size, IStr file = __FILE__, Sz line = __LINE__) {
        if (alignment == 0) alignment = defaultJokaMemoryAlignment;

        // NOTE: Align the address, not the offset.
        auto base = cast(Sz) data;
        auto alignedOffset = ((base + offset + (alignment - 1)) & ~(alignment - 1)) - base;
        if (alignedOffset > capacity || size > capacity - alignedOffset) return null;
        previousOffset = offset;
        offset = alignedOffset + size;
        lastPtr = cast(void*) (data + alignedOffset);
        return lastPtr;
    }

    void* realloc(Sz alignment, void* oldPtr, Sz oldSize, Sz newSize, IStr file = __FILE__, Sz line = __LINE__) {
        if (alignment == 0) alignment = defaultJokaMemoryAlignment;

        if (oldPtr == null) return malloc(alignment, newSize, file, line);
        auto copySize = oldSize <= newSize ? oldSize : newSize;
        if (oldPtr == lastPtr) {
            auto savedOffset = offset;
            auto savedPreviousOffset = previousOffset;
            offset = previousOffset;
            auto newPtr = malloc(alignment, newSize, file, line);
            if (newPtr == null) {
                offset = savedOffset;
                previousOffset = savedPreviousOffset;
                lastPtr = oldPtr;
                return null;
            }
            if (newPtr < oldPtr) {
                foreach (i; 0 .. copySize) (cast(ubyte*) newPtr)[i] = (cast(ubyte*) oldPtr)[i];
            } else if (newPtr > oldPtr) {
                foreach_reverse (i; 0 .. copySize) (cast(ubyte*) newPtr)[i] = (cast(ubyte*) oldPtr)[i];
            }
            return newPtr;
        }
        auto newPtr = malloc(alignment, newSize, file, line);
        if (newPtr == null) return null;
        jokaMemcpy(newPtr, oldPtr, copySize);
        return newPtr;
    }

    T* makeBlank(T)(IStr file = __FILE__, Sz line = __LINE__) {
        return cast(T*) malloc(T.alignof, T.sizeof);
    }

    T* make(T)(IStr file = __FILE__, Sz line = __LINE__) {
        auto result = makeBlank!T();
        if (result) *result = T.init;
        return result;
    }

    T* make(T)(const(T) value, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = makeBlank!T();
        if (result) *result = cast(T) value;
        return result;
    }

    T[] makeSliceBlank(T)(Sz length, IStr file = __FILE__, Sz line = __LINE__) {
        static if (T.sizeof == 0) return [];
        if (length > Sz.max / T.sizeof) return [];
        auto result = (cast(T*) malloc(T.alignof, T.sizeof * length))[0 .. length];
        if (result.ptr) return result;
        return [];
    }

    T[] makeSlice(T)(Sz length, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = makeSliceBlank!T(length);
        foreach (ref item; result) item = T.init;
        return result;
    }

    T[] makeSlice(T)(Sz length, const(T) value, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = makeSliceBlank!T(length);
        foreach (ref item; result) item = value;
        return result;
    }

    T[] makeSlice(T)(const(T)[] values, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = makeSliceBlank!T(values.length);
        if (result.ptr) result.ptr.jokaMemcpy(values.ptr, T.sizeof * values.length);
        return result;
    }

    T[] resizeSlice(T)(T* values, Sz oldLength, Sz newLength, IStr file = __FILE__, Sz line = __LINE__) {
        static if (T.sizeof == 0) return [];
        if (newLength > Sz.max / T.sizeof) return [];
        if (oldLength > Sz.max / T.sizeof) return [];
        auto result = (cast(T*) realloc(T.alignof, values, T.sizeof * oldLength, T.sizeof * newLength))[0 .. newLength];
        if (result.ptr) return result;
        return [];
    }

    void checkpoint() {
        checkpointOffset = offset;
    }

    void rollback() {
        rollback(checkpointOffset);
    }

    void rollback(Sz value) {
        offset = value;
        previousOffset = value;
        lastPtr = null;
    }

    void dropCheckpoint() {
        checkpointOffset = 0;
    }

    void clear() {
        checkpointOffset = 0;
        rollback(0);
    }

    void reset(IStr file = __FILE__, Sz line = __LINE__) {
        data = null;
        capacity = 0;
        clear();
    }

    MemoryContext toMemoryContext() {
        return MemoryContext(&this, &arenaAllocatorReallocWrapper);
    }
}

/// A dynamic arena allocator.
struct GrowingArena {
    Arena* head;
    Arena* current;
    Sz chunkCapacity;
    MemoryContext capture;

    // @--
    @trusted nothrow @nogc:

    this(MemoryContext capture, Sz chunkCapacity, IStr file = __FILE__, Sz line = __LINE__) {
        this.capture = capture;
        ready(chunkCapacity, file, line);
    }

    this(Sz chunkCapacity, IStr file = __FILE__, Sz line = __LINE__) {
        this(_memoryContext, chunkCapacity, file, line);
    }

    void ready(Sz newChunkCapacity, IStr file = __FILE__, Sz line = __LINE__) {
        free();
        auto chunk = _makeChunk(newChunkCapacity, file, line);
        if (chunk == null) return;
        head = chunk;
        current = head;
        chunkCapacity = newChunkCapacity;
    }

    // Allocates a chunk and its memory. Returns null if any allocation fails.
    Arena* _makeChunk(Sz capacity, IStr file, Sz line) {
        jokaEnsureCapture(capture);
        auto chunk = cast(Arena*) capture.malloc(0, Arena.sizeof, file, line);
        if (chunk == null) return null;
        auto chunkData = cast(ubyte*) capture.malloc(0, capacity, file, line);
        if (chunkData == null) {
            capture.free(0, chunk, Arena.sizeof, file, line);
            return null;
        }
        chunk.ready(chunkData, capacity);
        return chunk;
    }

    // Moves to the next chunk, making one if needed. Returns null if it fails.
    Arena* _nextChunk(IStr file, Sz line) {
        if (current.next == null) {
            auto chunk = _makeChunk(chunkCapacity, file, line);
            if (chunk == null) return null;
            current.next = chunk;
        }
        current = current.next;
        return current;
    }

    void* malloc(Sz alignment, Sz size, IStr file = __FILE__, Sz line = __LINE__) {
        if (alignment == 0) alignment = defaultJokaMemoryAlignment;

        if (current == null) return null;
        auto pp = current.malloc(alignment, size, file, line);
        if (pp == null && size <= chunkCapacity) {
            auto chunk = _nextChunk(file, line);
            if (chunk) pp = chunk.malloc(alignment, size, file, line);
        }
        return pp;
    }

    void* realloc(Sz alignment, void* oldPtr, Sz oldSize, Sz newSize, IStr file = __FILE__, Sz line = __LINE__) {
        if (alignment == 0) alignment = defaultJokaMemoryAlignment;

        if (current == null) return null;
        auto pp = current.realloc(alignment, oldPtr, oldSize, newSize, file, line);
        if (pp == null && newSize <= chunkCapacity) {
            auto chunk = _nextChunk(file, line);
            // The old block lives in an older chunk, so it is a plain copy.
            if (chunk) pp = chunk.realloc(alignment, oldPtr, oldSize, newSize, file, line);
        }
        return pp;
    }

    T* makeBlank(T)(IStr file = __FILE__, Sz line = __LINE__) {
        return cast(T*) malloc(T.alignof, T.sizeof, file, line);
    }

    T* make(T)(IStr file = __FILE__, Sz line = __LINE__) {
        auto result = makeBlank!T(file, line);
        if (result) *result = T.init;
        return result;
    }

    T* make(T)(const(T) value, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = makeBlank!T(file, line);
        if (result) *result = cast(T) value;
        return result;
    }

    T[] makeSliceBlank(T)(Sz length, IStr file = __FILE__, Sz line = __LINE__) {
        static if (T.sizeof == 0) return [];
        if (length > Sz.max / T.sizeof) return [];
        auto result = (cast(T*) malloc(T.alignof, T.sizeof * length, file, line))[0 .. length];
        if (result.ptr) return result;
        return [];
    }

    T[] makeSlice(T)(Sz length, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = makeSliceBlank!T(length, file, line);
        foreach (ref item; result) item = T.init;
        return result;
    }

    T[] makeSlice(T)(Sz length, const(T) value, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = makeSliceBlank!T(length, file, line);
        foreach (ref item; result) item = value;
        return result;
    }

    T[] makeSlice(T)(const(T)[] values, IStr file = __FILE__, Sz line = __LINE__) {
        auto result = makeSliceBlank!T(values.length, file, line);
        if (result.ptr) result.ptr.jokaMemcpy(values.ptr, T.sizeof * values.length);
        return result;
    }

    T[] resizeSlice(T)(T* values, Sz oldLength, Sz newLength, IStr file = __FILE__, Sz line = __LINE__) {
        static if (T.sizeof == 0) return [];
        if (newLength > Sz.max / T.sizeof) return [];
        if (oldLength > Sz.max / T.sizeof) return [];
        auto result = (cast(T*) realloc(T.alignof, values, T.sizeof * oldLength, T.sizeof * newLength))[0 .. newLength];
        if (result.ptr) return result;
        return [];
    }

    void free(IStr file = __FILE__, Sz line = __LINE__) {
        auto chunk = head;
        while (chunk) {
            auto next = chunk.next;
            capture.free(0, chunk.data, chunk.capacity, file, line);
            capture.free(0, chunk, typeof(*chunk).sizeof, file, line);
            chunk = next;
        }
        head = null;
        current = null;
        chunkCapacity = 0;
    }

    // @--
    @trusted nothrow @nogc:

    void clear() {
        auto chunk = head;
        while (chunk) {
            auto next = chunk.next;
            chunk.clear();
            chunk = next;
        }
        current = head;
    }

    MemoryContext toMemoryContext() {
        return MemoryContext(&this, &growingArenaAllocatorReallocWrapper);
    }
}

struct _ScopedArena(T) {
    T* _currentArena;
    Sz _currentArenaCheckpointOffset;
    static if (is(T == GrowingArena)) {
        Arena* _currentArenaCheckpointChunk;
    }

    // @--
    @trusted nothrow:

    @nogc
    this(ref T data) {
        this._currentArena = &data;
        static if (is(T == Arena)) {
            this._currentArenaCheckpointOffset = data.offset;
        } else static if (is(T == GrowingArena)) {
            this._currentArenaCheckpointChunk = data.current;
            if (data.current) this._currentArenaCheckpointOffset = data.current.offset;
        }
    }

    @nogc
    ~this() {
        static if (is(T == Arena)) {
            _currentArena.rollback(_currentArenaCheckpointOffset);
        } else static if (is(T == GrowingArena)) {
            if (_currentArenaCheckpointChunk == null) {
                _currentArena.clear();
                return;
            }
            _currentArenaCheckpointChunk.rollback(_currentArenaCheckpointOffset);
            for (auto chunk = _currentArenaCheckpointChunk.next; chunk; chunk = chunk.next) chunk.clear();
            _currentArena.current = _currentArenaCheckpointChunk;
        } else {
            _currentArena.clear();
        }
    }

    void* malloc(Sz alignment, Sz size, IStr file = __FILE__, Sz line = __LINE__) {
        return _currentArena.malloc(alignment, size, file, line);
    }

    void* realloc(Sz alignment, void* oldPtr, Sz oldSize, Sz newSize, IStr file = __FILE__, Sz line = __LINE__) {
        return _currentArena.realloc(alignment, oldPtr, oldSize, newSize, file, line);
    }

    T* makeBlank(T)(IStr file = __FILE__, Sz line = __LINE__) {
        return _currentArena.makeBlank!T(file, line);
    }

    T* make(T)(IStr file = __FILE__, Sz line = __LINE__) {
        return _currentArena.make!T(file, line);
    }

    T* make(T)(const(T) value, IStr file = __FILE__, Sz line = __LINE__) {
        return _currentArena.make!T(value, file, line);
    }

    T[] makeSliceBlank(T)(Sz length, IStr file = __FILE__, Sz line = __LINE__) {
        return _currentArena.makeSliceBlank!T(length, file, line);
    }

    T[] makeSlice(T)(Sz length, IStr file = __FILE__, Sz line = __LINE__) {
        return _currentArena.makeSlice!T(length, file, line);
    }

    T[] makeSlice(T)(Sz length, const(T) value, IStr file = __FILE__, Sz line = __LINE__) {
        return _currentArena.makeSlice!T(length, value, file, line);
    }

    T[] resizeSlice(T)(T* values, Sz oldLength, Sz newLength, IStr file = __FILE__, Sz line = __LINE__) {
        return _currentArena.resizeSlice!T(values, oldLength, newLength, file, line);
    }
}

/// A RAII helper for arenas.
@trusted
_ScopedArena!T ScopedArena(T)(ref T arena) {
    return _ScopedArena!T(arena);
}

@trusted @nogc
void* arenaAllocatorReallocWrapper(void* allocatorState, Sz alignment, void* oldPtr, Sz oldSize, Sz newSize, IStr file, Sz line) {
    return (cast(Arena*) allocatorState).realloc(alignment, oldPtr, oldSize, newSize, file, line);
}

@trusted @nogc
void* growingArenaAllocatorReallocWrapper(void* allocatorState, Sz alignment, void* oldPtr, Sz oldSize, Sz newSize, IStr file, Sz line) {
    return (cast(GrowingArena*) allocatorState).realloc(alignment, oldPtr, oldSize, newSize, file, line);
}

@trusted @nogc
IStr gridIndexErrorMessage(Sz row, Sz col) {
    IStr[2] fmtStrs = [
        "Index {}",
        ", {} does not exist.",
    ];
    return fmtSignedGroup(fmtStrs, row, col);
}

@trusted @nogc
IStr genIndexErrorMessage(Sz value, Sz generation) {
    IStr[2] fmtStrs = [
        "Index {} ",
        "with generation {} does not exist.",
    ];
    return fmtSignedGroup(fmtStrs, value, generation);
}

@trusted @nogc pragma(inline, true) {
    Sz findListCapacity(Sz length, Sz currentCapacity = 0) {
        Sz result = currentCapacity ? currentCapacity : defaultListCapacity;
        if (result + 1 == length) return result + result;
        while (result < length) result += result;
        return result;
    }

    Sz findListCapacityFastAndAssumeOneAddedItemInLength(Sz length, Sz currentCapacity = 0) {
        Sz result = currentCapacity ? currentCapacity : defaultListCapacity;
        return (result + 1 == length) ? result + result : result;
    }

    Sz findGridIndex(Sz row, Sz col, Sz colCount) {
        return colCount * row + col;
    }
}

/// Formats a string using a list and returns the resulting formatted string.
/// The list is cleared before writing if `canAppend` is false.
/// For details on formatting behavior, see the `fmtIntoBufferWithStrs` function in the `ascii` module.
IStr fmtIntoListWithStrs(S = LStr)(ref S list, bool canAppend, IStr fmtStr, IStr[] args...) {
    if (!canAppend) list.clear();
    IStr tempSlice;
    auto fmtStrIndex = 0;
    auto argIndex = 0;
    while (fmtStrIndex < fmtStr.length) {
        auto c1 = fmtStr[fmtStrIndex];
        auto c2 = fmtStrIndex + 1 >= fmtStr.length ? '+' : fmtStr[fmtStrIndex + 1];
        if (c1 == defaultAsciiFmtArgStr[0] && c2 == defaultAsciiFmtArgStr[1]) {
            if (argIndex == args.length) assert(0, "A placeholder doesn't have an argument.");
            static if (S.hasFixedCapacity) { if (list.capacity < list.length + args[argIndex].length) return list[0 .. 0]; }
            list.append(args[argIndex]);
            fmtStrIndex += 2;
            argIndex += 1;
        } else {
            list.append(c1);
            fmtStrIndex += 1;
        }
    }
    return list.items;
}

/// Formats a string using a list and returns the resulting formatted string.
/// The list is cleared before writing if `canAppend` is false.
/// For details on formatting behavior, see the `fmtIntoBufferWithStrs` function in the `ascii` module.
IStr fmtIntoList(S = LStr, A...)(ref S list, bool canAppend, IStr fmtStr, A args) {
    // `fmtIntoBuffer` body copy-pasted here with some changes.
    static assert(args.length <= defaultAsciiFmtArgBufferCount, "Too many format arguments.");
    foreach (i, ref dataBuffer; _fmtIntoBufferDataBuffer) {
        auto tempSlice = dataBuffer[];
        static foreach (j, arg; args) {
            if (i == j && tempSlice.copyStr(arg.toStr())) return "";
        }
        _fmtIntoBufferSliceBuffer[i] = tempSlice;
    }
    return fmtIntoListWithStrs!S(list, canAppend, fmtStr, _fmtIntoBufferSliceBuffer[0 .. args.length]);
}

/// Prints formatted text to the given buffer.
/// For details on formatting, see the `fmtIntoBuffer` function.
IStr sprintf(S = LStr, A...)(ref S buffer, IStr fmtStr, A args) {
    static if (isStrContainerType!S) {
        return fmtIntoList(buffer, true, fmtStr, args);
    } else {
        return fmtIntoBuffer(buffer, fmtStr, args);
    }
}

/// Frees only the items within the container without freeing the container itself.
/// Calls `free` on each item, passing `file` and `line` if supported.
void freeOnlyItems(T)(ref T container, IStr file = __FILE__, Sz line = __LINE__) {
    foreach (ref item; container.items) {
        static if (__traits(compiles, item.free(file, line))) {
            item.free(file, line);
        } else {
            item.free();
        }
    }
}

/// Frees all items within the container and then frees the container itself.
/// Equivalent to calling `freeOnlyItems` followed by `free` on the container.
void freeWithItems(T)(ref T container, IStr file = __FILE__, Sz line = __LINE__) {
    container.freeOnlyItems(file, line);
    container.free(file, line);
}

@__ctfe
bool isContainerType(T)() {
    return __traits(hasMember, T, "isBasicContainer");
}

@__ctfe
bool isBasicContainerType(T)() {
    static if (__traits(hasMember, T, "isBasicContainer")) {
        return T.isBasicContainer;
    } else {
        return false;
    }
}

@__ctfe
bool isBufferContainerType(T)() {
    static if (__traits(hasMember, T, "isBufferContainer")) {
        return T.isBufferContainer;
    } else {
        return false;
    }
}

@__ctfe
bool isFixedContainerType(T)() {
    static if (__traits(hasMember, T, "hasFixedCapacity")) {
        return T.hasFixedCapacity;
    } else {
        return false;
    }
}

// NOTE:
//   D=List,BufferList,FixedList
//   D.Item=SparseListItem
@__ctfe
bool isSparseContainerPartsValid(T, D)() {
    static if (__traits(hasMember, D, "isBasicContainer")) {
        static if (D.isBasicContainer && __traits(hasMember, D.Item, "value") && __traits(hasMember, D.Item, "flag")) {
            return is(D.Item.Item == T);
        } else {
            return false;
        }
    } else {
        return false;
    }
}

// NOTE:
//   D=SparseList
//   G=List,BufferList,FixedList
@__ctfe
bool isGenContainerPartsValid(T, D, G)() {
    static if (__traits(hasMember, D, "isBasicContainer")) {
        static if (isSparseContainerPartsValid!(T, D.Data)) {
            static if (__traits(hasMember, G, "isBasicContainer")) {
                return G.isBasicContainer && G.hasFixedCapacity == D.hasFixedCapacity;
            } else {
                return false;
            }
        } else {
            return false;
        }
    } else {
        return false;
    }
}

@__ctfe
bool isLStrType(T)() {
    return is(T == List!char);
}

@__ctfe
bool isBStrType(T)() {
    return is(T == BufferList!char);
}

@__ctfe
bool isFStrType(T)() {
    return is(T == FixedList!(char, N), Sz N);
}

@__ctfe
bool isStrContainerType(T)() {
    return is(T == List!char) || is(T == BufferList!char) || is(T == FixedList!(char, N), Sz N);
}

// Function test.
unittest {
    assert(findListCapacity(0) == defaultListCapacity);
    assert(findListCapacity(defaultListCapacity) == defaultListCapacity);
    assert(findListCapacity(defaultListCapacity + 1) == defaultListCapacity * 2);
    assert(findListCapacity(defaultListCapacity + 2) == defaultListCapacity * 2);

    assert(findListCapacityFastAndAssumeOneAddedItemInLength(0, 0) == defaultListCapacity);
    assert(findListCapacityFastAndAssumeOneAddedItemInLength(defaultListCapacity, 0) == defaultListCapacity);
    assert(findListCapacityFastAndAssumeOneAddedItemInLength(defaultListCapacity + 1, 0) == defaultListCapacity * 2);
    assert(findListCapacityFastAndAssumeOneAddedItemInLength(defaultListCapacity + 2, 0) == defaultListCapacity);

    enum x2 = defaultListCapacity * 2;
    assert(findListCapacityFastAndAssumeOneAddedItemInLength(0, x2) == x2);
    assert(findListCapacityFastAndAssumeOneAddedItemInLength(x2 - 1, x2) == x2);
    assert(findListCapacityFastAndAssumeOneAddedItemInLength(x2 - 2, x2) == x2);
    assert(findListCapacityFastAndAssumeOneAddedItemInLength(x2, x2) == x2);
    assert(findListCapacityFastAndAssumeOneAddedItemInLength(x2 + 1, x2) == x2 * 2);
    assert(findListCapacityFastAndAssumeOneAddedItemInLength(x2 + 2, x2) == x2);
}

// List test.
unittest {
    LStr text;

    text = LStr();
    assert(text.length == 0);
    assert(text.capacity == 0);
    assert(text.ptr == null);

    text = LStr("abc");
    assert(text.length == 3);
    assert(text.capacity == defaultListCapacity);
    assert(text.ptr != null);
    text.free();
    assert(text.length == 0);
    assert(text.capacity == 0);
    assert(text.ptr == null);

    text = LStr("Hello world!");
    assert(text.length == "Hello world!".length);
    assert(text.ptr != null);
    assert(text[] == text.items);
    assert(text[0] == text.items[0]);
    assert(text[0 .. $] == text.items[0 .. $]);
    assert(text[0] == 'H');
    text[0] = 'h';
    text[0] += 1;
    text[0] -= 1;
    assert(text[0] == 'h');
    text.append("!!");
    assert(text[] == "hello world!!!");
    text.resize(0);
    assert(text[] == "");
    assert(text.length == 0);
    text.resize(1);
    assert(text[0] == char.init);
    assert(text.length == 1);
    text.clear();
    text.reserve(5);
    assert(text.length == 0);
    text.reserve(defaultListCapacity + 1);
    assert(text.length == 0);
    assert(text.capacity == defaultListCapacity * 2);

    assert(text.fmtIntoList(false, "Hello {}!", "world") == "Hello world!");
    assert(text.fmtIntoList(false, "({}, {})", -69, -420) == "(-69, -420)");

    text.free();

    List!int numbers;
    int[3] values = [1, 2, 3];
    int[2] shifted = [2, 3];
    int[2] removed = [4, 3];

    numbers.remove(0);
    numbers.removeShift(0);
    numbers.pop();
    numbers.popFront();
    assert(numbers.length == 0);

    assert(!numbers.append(values[]));
    assert(!numbers.push(4));
    assert(numbers.length == 4);
    assert(numbers[][0 .. 3] == values[]);
    assert(numbers[][3] == 4);

    numbers.remove(4);
    numbers.removeShift(4);
    numbers.removeShift(Sz.max);
    assert(numbers.length == 4);

    numbers.removeShift(0);
    assert(numbers[][0 .. 2] == shifted[]);
    numbers.remove(0);
    assert(numbers[] == removed[]);
    numbers.popFront();
    numbers.pop();
    assert(numbers.length == 0);

    numbers.push(9);
    numbers.clear();
    numbers.resize(2);
    assert(numbers[][0] == 0 && numbers[][1] == 0);
    numbers.clear();

    assert(!numbers.append(values[]));
    foreach (i; 0 .. 5) assert(!numbers.append(numbers[]));
    assert(numbers.length == 96);
    foreach (i, number; numbers[]) assert(number == i % 3 + 1);

    numbers.resize(3);
    while (numbers.length < numbers.capacity) numbers.push(0);
    auto oldLength = numbers.length;
    auto oldCapacity = numbers.capacity;
    assert(!numbers.appendSource(__FILE__, __LINE__, numbers[1 .. 3]));
    assert(numbers.capacity > oldCapacity);
    assert(numbers.length == oldLength + 2);
    assert(numbers[oldLength] == 2 && numbers[oldLength + 1] == 3);

    oldLength = numbers.length;
    assert(!numbers.append(numbers[0 .. 0]));
    assert(numbers.length == oldLength);
    numbers.free();
}

// FixedList test.
unittest {
    FStr!64 text;

    text = FStr!64();
    assert(text.length == 0);
    text.resize(63);
    assert(text.length == 63);
    text.appendBlank();
    assert(text.length == 64);

    text = FStr!64("abc");
    assert(text.length == 3);
    text.clear();
    assert(text.length == 0);

    text = FStr!64("Hello world!");
    assert(text.length == "Hello world!".length);
    assert(text[] == text.items);
    assert(text[0] == text.items[0]);
    assert(text[0 .. $] == text.items[0 .. $]);
    assert(text[0] == 'H');
    text[0] = 'h';
    text[0] += 1;
    text[0] -= 1;
    assert(text[0] == 'h');
    text.append("!!");
    assert(text[] == "hello world!!!");
    text.resize(0);
    assert(text[] == "");
    assert(text.length == 0);
    text.resize(1);
    assert(text[0] == char.init);
    assert(text.length == 1);
    text.clear();

    auto text2 = FStr!4();
    text2.push('a');
    text2.push('b');
    text2.push('c');
    text2.push('d');
    assert(text2[] == "abcd");
    text2.append("AAA");
    assert(text2[] == "abcd");

    FixedList!(int, 8) numbers;
    int[3] values = [1, 2, 3];
    int[2] shifted = [2, 3];
    int[2] removed = [4, 3];

    numbers.remove(0);
    numbers.removeShift(0);
    numbers.pop();
    numbers.popFront();
    assert(numbers.length == 0);

    assert(!numbers.append(values[]));
    assert(!numbers.push(4));
    assert(numbers.length == 4);
    assert(numbers[][0 .. 3] == values[]);
    assert(numbers[][3] == 4);

    numbers.remove(4);
    numbers.removeShift(4);
    numbers.removeShift(Sz.max);
    assert(numbers.length == 4);

    numbers.removeShift(0);
    assert(numbers[][0 .. 2] == shifted[]);
    numbers.remove(0);
    assert(numbers[] == removed[]);
    numbers.popFront();
    numbers.pop();
    assert(numbers.length == 0);

    numbers.push(9);
    numbers.clear();
    numbers.resize(2);
    assert(numbers[][0] == 0 && numbers[][1] == 0);
    numbers.clear();

    assert(!numbers.append(values[]));
    assert(!numbers.append(values[]));
    assert(numbers.append(values[]));
    assert(numbers.length == 6);
    assert(!numbers.push(7));
    assert(!numbers.push(8));
    assert(numbers.push(9));
    assert(numbers.resize(9));
    assert(numbers.length == 8);
}

// BufferList test.
@trusted
unittest {
    BStr text;
    char[64] buffer;

    text = BStr(buffer);
    assert(text.length == 0);
    text.resize(63);
    assert(text.length == 63);
    text.appendBlank();
    assert(text.length == 64);

    text = BStr(buffer, "abc");
    assert(text.length == 3);
    text.clear();
    assert(text.length == 0);

    text = BStr(buffer, "Hello world!");
    assert(text.length == "Hello world!".length);
    assert(text[] == text.items);
    assert(text[0] == text.items[0]);
    assert(text[0 .. $] == text.items[0 .. $]);
    assert(text[0] == 'H');
    text[0] = 'h';
    text[0] += 1;
    text[0] -= 1;
    assert(text[0] == 'h');
    text.append("!!");
    assert(text[] == "hello world!!!");
    text.resize(0);
    assert(text[] == "");
    assert(text.length == 0);
    text.resize(1);
    assert(text[0] == char.init);
    assert(text.length == 1);
    text.clear();

    auto text2 = BStr(buffer[0 .. 4]);
    text2.push('a');
    text2.push('b');
    text2.push('c');
    text2.push('d');
    assert(text2[] == "abcd");
    text2.append("AAA");
    assert(text2[] == "abcd");

    int[8] numbersBuffer;
    auto numbers = BufferList!int(numbersBuffer[]);
    int[3] values = [1, 2, 3];
    int[2] shifted = [2, 3];
    int[2] removed = [4, 3];

    numbers.remove(0);
    numbers.removeShift(0);
    numbers.pop();
    numbers.popFront();
    assert(numbers.length == 0);

    assert(!numbers.append(values[]));
    assert(!numbers.push(4));
    assert(numbers.length == 4);
    assert(numbers[][0 .. 3] == values[]);
    assert(numbers[][3] == 4);

    numbers.remove(4);
    numbers.removeShift(4);
    numbers.removeShift(Sz.max);
    assert(numbers.length == 4);

    numbers.removeShift(0);
    assert(numbers[][0 .. 2] == shifted[]);
    numbers.remove(0);
    assert(numbers[] == removed[]);
    numbers.popFront();
    numbers.pop();
    assert(numbers.length == 0);

    numbers.push(9);
    numbers.clear();
    numbers.resize(2);
    assert(numbers[][0] == 0 && numbers[][1] == 0);
    numbers.clear();

    assert(!numbers.append(values[]));
    assert(!numbers.append(values[]));
    assert(numbers.append(values[]));
    assert(numbers.length == 6);
    assert(!numbers.push(7));
    assert(!numbers.push(8));
    assert(numbers.push(9));
    assert(numbers.resize(9));
    assert(numbers.length == 8);
}

// SparseList test.
unittest {
    SparseList!int numbers;

    numbers = SparseList!int();
    assert(numbers.length == 0);
    assert(numbers.capacity == 0);
    assert(numbers.hotIndex == 0);
    assert(numbers.openIndex == 0);

    numbers = SparseList!int(1, 2, 3);
    assert(numbers.length == 3);
    assert(numbers.capacity == defaultListCapacity);
    assert(numbers.hotIndex == 2);
    assert(numbers.openIndex == 3);
    assert(numbers[0] == 1);
    assert(numbers[1] == 2);
    assert(numbers[2] == 3);
    numbers[0] = 1;
    numbers[0] += 1;
    numbers[0] -= 1;
    assert(numbers.has(0) == true);
    assert(numbers.has(1) == true);
    assert(numbers.has(2) == true);
    assert(numbers.has(3) == false);
    numbers.remove(1);
    assert(numbers.has(0) == true);
    assert(numbers.has(1) == false);
    assert(numbers.has(2) == true);
    assert(numbers.has(3) == false);
    assert(numbers.hotIndex == 1);
    assert(numbers.openIndex == 1);
    numbers.append(1);
    assert(numbers.has(0) == true);
    assert(numbers.has(1) == true);
    assert(numbers.has(2) == true);
    assert(numbers.has(3) == false);
    assert(numbers.hotIndex == 1);
    assert(numbers.openIndex == 1);
    numbers.append(4);
    assert(numbers.has(0) == true);
    assert(numbers.has(1) == true);
    assert(numbers.has(2) == true);
    assert(numbers.has(3) == true);
    assert(numbers.hotIndex == 3);
    assert(numbers.openIndex == 4);
    numbers.clear();
    numbers.append(1);
    assert(numbers.has(0) == true);
    assert(numbers.has(1) == false);
    assert(numbers.has(2) == false);
    assert(numbers.has(3) == false);
    assert(numbers.hotIndex == 0);
    assert(numbers.openIndex == 1);
    numbers.free();
    assert(numbers.length == 0);
    assert(numbers.capacity == 0);
    assert(numbers.hotIndex == 0);
    assert(numbers.openIndex == 0);

    numbers = SparseList!int(4, 5, 6, 7);
    numbers.remove(0);
    numbers.remove(2);
    auto ids = numbers.ids;
    assert(ids.empty == false);
    assert(ids.front == 1);
    ids.popFront();
    assert(ids.empty == false);
    assert(ids.front == 3);
    ids.popFront();
    assert(ids.empty == true);
    numbers.free();
}

// GenList test
unittest {
    GenList!int numbers;
    GenIndex index;

    numbers = GenList!int();
    assert(numbers.length == 0);
    assert(numbers.capacity == 0);

    index = numbers.append(1);
    assert(numbers.length == 1);
    assert(numbers.capacity == defaultListCapacity);
    assert(index.value == 0);
    assert(index.generation == 0);
    assert(numbers[index] == 1);

    index = numbers.append(2);
    assert(numbers.length == 2);
    assert(numbers.capacity == defaultListCapacity);
    assert(index.value == 1);
    assert(index.generation == 0);
    assert(numbers[index] == 2);

    index = numbers.append(3);
    assert(numbers.length == 3);
    assert(numbers.capacity == defaultListCapacity);
    assert(index.value == 2);
    assert(index.generation == 0);
    assert(numbers[index] == 3);

    numbers[GenIndex(0, 0)] = 1;
    numbers[GenIndex(0, 0)] += 1;
    numbers[GenIndex(0, 0)] -= 1;
    assert(numbers.has(GenIndex(1, 0)) == true);
    assert(numbers.has(GenIndex(2, 0)) == true);
    assert(numbers.has(GenIndex(3, 0)) == false);
    numbers.remove(GenIndex(1, 0));
    assert(numbers.has(GenIndex(0, 0)) == true);
    assert(numbers.has(GenIndex(1, 0)) == false);
    assert(numbers.has(GenIndex(2, 0)) == true);
    assert(numbers.has(GenIndex(3, 0)) == false);
    numbers.append(1);
    assert(numbers.has(GenIndex(0, 0)) == true);
    assert(numbers.has(GenIndex(1, 1)) == true);
    assert(numbers.has(GenIndex(2, 0)) == true);
    assert(numbers.has(GenIndex(3, 0)) == false);
    numbers.append(4);
    assert(numbers.has(GenIndex(0, 0)) == true);
    assert(numbers.has(GenIndex(1, 1)) == true);
    assert(numbers.has(GenIndex(2, 0)) == true);
    assert(numbers.has(GenIndex(3, 0)) == true);
    numbers.clear();
    numbers.append(1);
    assert(numbers.has(GenIndex(0, 1)) == true);
    assert(numbers.has(GenIndex(1, 0)) == false);
    assert(numbers.has(GenIndex(1, 1)) == false);
    assert(numbers.has(GenIndex(2, 0)) == false);
    assert(numbers.has(GenIndex(3, 0)) == false);
    numbers.free();
    assert(numbers.length == 0);
    assert(numbers.capacity == 0);
}

// BitList test
unittest {
    auto bits = BitList();

    bits.push(true);
    bits.push(false);
    bits.push(true);

    assert(bits.length == 3);
    assert(bits[0] == true);
    assert(bits[1] == false);
    assert(bits[2] == true);

    bits[1] = true;
    assert(bits[1] == true);

    foreach (i; 0 .. 30) {
        bits.push(false);
    }
    bits.push(true);

    bits.remove(0);
    assert(bits.length == 33);
    assert(bits[0] == true);

    bits.removeShift(1);
    assert(bits.length == 32);
    assert(bits[1] == true);

    bits.clear();
    assert(bits.length == 0);
    assert(bits.isEmpty());

    bits.push(true);
    assert(bits[0] == true);
}

// Grid test
unittest {
    Grid!int numbers;
    auto rowCount = 64;
    auto colCount = 64;
    auto capacity = rowCount * colCount;

    assert(numbers.length == 0);
    assert(numbers.capacity == 0);
    assert(numbers.ptr == null);
    assert(numbers.rowCount == 0);
    assert(numbers.colCount == 0);

    numbers = Grid!int(rowCount, colCount, -1);
    assert(numbers.length == capacity);
    assert(numbers.capacity == capacity);
    assert(numbers.ptr != null);
    assert(numbers.rowCount == rowCount);
    assert(numbers.colCount == colCount);
    assert(numbers[0, 0] == -1);
    assert(numbers[rowCount - 1, colCount - 1] == -1);
    numbers[0, 0] = 0;
    numbers[0, 0] += 1;
    numbers[0, 0] -= 1;
    assert(numbers.has(7, colCount) == false);
    assert(numbers.has(rowCount, 7) == false);
    assert(numbers.has(rowCount, colCount) == false);
    numbers.free();
    assert(numbers.length == 0);
    assert(numbers.capacity == 0);
    assert(numbers.ptr == null);
    assert(numbers.rowCount == 0);
    assert(numbers.colCount == 0);
}

// Arena test
@trusted
unittest {
    Arena arena;
    int* number;
    ubyte[512] buffer;

    arena = Arena(buffer);
    assert(arena.capacity == 512);
    assert(arena.offset == 0);
    assert(arena.data != null);
    number = arena.make(69);
    assert(*number == 69);
    number = arena.make(420);
    assert(*number == 420);
    arena.clear();
    assert(arena.offset == 0);
    assert(arena.data != null);
    assert(arena.malloc(512, 1) != null);
    assert(arena.malloc(512, 1) == null);
    arena.reset();
    assert(arena.capacity == 0);
    assert(arena.offset == 0);
    assert(arena.data == null);

    arena = Arena(buffer);
    with (ScopedArena(arena)) {
        make!char('C');
        with (ScopedArena(arena)) {
            make!short(2);
            make!char('D');
            assert(arena.offset == 5);
        }
        assert(arena.offset == 1);
    }
    assert(arena.offset == 0);
    arena.reset();

    arena = Arena(buffer);
    auto dynamicArray = BStr(arena.makeSlice!char(2));
    assert(dynamicArray.push('D') == false);
    assert(dynamicArray.push('D') == false);
    assert(dynamicArray.push('D') == true);
    if (dynamicArray.push('D')) {
        dynamicArray.growCapacity(arena);
    }
    assert(dynamicArray.push('D') == false);
    assert(dynamicArray.length == 3);
    assert(dynamicArray.capacity == 4);
    foreach (item; dynamicArray) assert(item == 'D');
}

unittest {
    // BufferList and FixedList must not write out of bounds when an append does not fit.
    char[4] storage = 'x';
    auto buffer = BStr(storage[0 .. 2]);
    assert(buffer.append("abc") == true);
    assert(buffer.length == 0);
    assert(buffer.append("ab") == false);
    assert(buffer.items == "ab");
    assert(buffer.append("") == false);
    assert(buffer.append("c") == true);
    assert(storage[2] == 'x' && storage[3] == 'x');

    FixedList!(char, 2) fixed;
    assert(fixed.append("abc") == true);
    assert(fixed.length == 0);
    assert(fixed.append("ab") == false);
    assert(fixed.items == "ab");
}

@trusted
unittest {
    // A failed arena realloc must keep the old block alive.
    ubyte[64] buffer;
    auto arena = Arena(buffer);
    auto a = cast(ubyte*) arena.malloc(1, 16);
    foreach (i; 0 .. 16) a[i] = cast(ubyte) i;
    auto grown = cast(ubyte*) arena.realloc(1, a, 16, 1000);
    assert(grown == null);
    auto b = cast(ubyte*) arena.malloc(1, 8);
    assert(b >= a + 16);
    foreach (i; 0 .. 16) assert(a[i] == i);
    // Huge sizes must not wrap around.
    assert(arena.malloc(1, Sz.max) == null);
}

@trusted
unittest {
    // GrowingArena must keep using the chunk it moved to, also after a clear.
    auto arena = GrowingArena(16);
    auto a = arena.malloc(1, 16);
    auto b = arena.malloc(1, 16);
    assert(a != null && b != null && a != b);
    auto c = arena.malloc(1, 8);
    assert(c != null && c != a && c != b);
    assert(arena.malloc(1, 17) == null);
    arena.clear();
    assert(arena.current == arena.head);
    assert(arena.malloc(1, 16) == a);
    auto d = arena.malloc(1, 16);
    assert(d == b);
    auto e = arena.malloc(1, 8);
    assert(e == c);

    arena.clear();
    auto kept = cast(ubyte*) arena.malloc(1, 4);
    foreach (i; 0 .. 4) kept[i] = 7;
    with (ScopedArena(arena)) {
        arena.malloc(1, 12);
        assert(arena.malloc(1, 16) == b);
        with (ScopedArena(arena)) {
            arena.malloc(1, 16);
            assert(arena.current == arena.head.next.next);
        }
        assert(arena.current == arena.head.next);
        assert(arena.current.offset == 16);
        assert(arena.current.next.offset == 0);
    }
    assert(arena.current == arena.head);
    assert(arena.current.offset == 4);
    assert(arena.head.next.offset == 0);
    foreach (i; 0 .. 4) assert(kept[i] == 7);
    assert(arena.malloc(1, 12) == kept + 4);
    assert(arena.malloc(1, 16) == b);
    arena.free();

    with (ScopedArena(arena)) {
        assert(arena.malloc(1, 1) == null);
    }
    assert(arena.head == null && arena.current == null);
}
