// ---
// Copyright 2026 Alexandros F. G. Kapretsos
// SPDX-License-Identifier: MIT
// Email: alexandroskapretsos@gmail.com
// Project: https://github.com/Kapendev/joka
// ---

/// The `math` module provides mathematical data structures and functions.
module parin.joka.math;

import parin.joka.types;

@safe nothrow @nogc:

enum epsilon = 0.0001;                                /// The value of epsilon.
enum euler   = 2.71828182845904523536028747135266249; /// The value of Euler's number.
enum log2e   = 1.44269504088896340735992468100189214; /// The value of log2(e).
enum log10e  = 0.43429448190325182765112891891660508; /// The value of log10(e).
enum ln2     = 0.69314718055994530941723212145817656; /// The value of ln(2).
enum ln10    = 2.30258509299404568401799145468436421; /// The value of ln(10).
enum pi      = 3.14159265358979323846264338327950288; /// The value of PI.
enum pi2     = pi / 2.0;                              /// The value of PI / 2.
enum pi4     = pi / 4.0;                              /// The value of PI / 4.
enum pi180   = pi / 180.0;                            /// The value of PI / 180.
enum dpi     = 1.0 / pi;                              /// The value of 1 / PI.
enum dpi2    = 2.0 / pi;                              /// The value of 2 / PI.
enum dpi180  = 180.0 / pi;                            /// The value of 180 / PI.
enum sqrt2   = 1.41421356237309504880168872420969808; /// The value of sqrt(2).
enum dsqrt2  = 0.70710678118654752440084436210484903; /// The value of 1 / sqrt(2).

alias Vec2  = GVec2!float;  /// A 2D vector using floats.
alias Vec3  = GVec3!float;  /// A 3D vector using floats.
alias Vec4  = GVec4!float;  /// A 4D vector using floats.
alias IVec2 = GVec2!int;    /// A 2D vector using ints.
alias IVec3 = GVec3!int;    /// A 3D vector using ints.
alias IVec4 = GVec4!int;    /// A 4D vector using ints.
alias DVec2 = GVec2!double; /// A 2D vector using doubles.
alias DVec3 = GVec3!double; /// A 3D vector using doubles.
alias DVec4 = GVec4!double; /// A 4D vector using doubles.

alias Rect  = GRect!float;        /// A 2D rectangle using floats.
alias Circ  = GCirc!float;        /// A 2D circle using floats.
alias Line  = GLine!float;        /// A 2D line using floats.
alias IRect = GRect!int;          /// A 2D rectangle using ints.
alias SRect = GRect!(int, short); /// A 2D rectangle using ints for the position and shorts for the size.

alias Tween  = GTween!float; /// A tween using floats.
alias Tween2 = GTween!Vec2;  /// A tween using 2D vectors.

/// A function used for rounding.
alias RoundingFunc = float function(float x);
/// A function used for rounding.
alias Rounding64Func = double function(double x);
/// A function used for easing.
alias EasingFunc = float function(float x);

/// A type representing rounding functions.
enum Rounding : ubyte {
    none,  /// No rounding.
    floor, /// Round down.
    round, /// Round to nearest.
    ceil,  /// Round up.
}

/// A type representing easing functions.
enum Easing : ubyte {
    linear,       /// Constant speed.
    inSine,       /// Slow start.
    outSine,      /// Slow end.
    inOutSine,    /// Slow start and end.
    inCubic,      /// Cubic in.
    outCubic,     /// Cubic out.
    inOutCubic,   /// Cubic in-out.
    inQuint,      /// Quintic in.
    outQuint,     /// Quintic out.
    inOutQuint,   /// Quintic in-out.
    inCirc,       /// Circular in.
    outCirc,      /// Circular out.
    inOutCirc,    /// Circular in-out.
    inElastic,    /// Elastic in.
    outElastic,   /// Elastic out.
    inOutElastic, /// Elastic in-out.
    inQuad,       /// Quadratic in.
    outQuad,      /// Quadratic out.
    inOutQuad,    /// Quadratic in-out.
    inQuart,      /// Quartic in.
    outQuart,     /// Quartic out.
    inOutQuart,   /// Quartic in-out.
    inExpo,       /// Exponential in.
    outExpo,      /// Exponential out.
    inOutExpo,    /// Exponential in-out.
    inBack,       /// Back in.
    outBack,      /// Back out.
    inOutBack,    /// Back in-out.
    inBounce,     /// Bounce in.
    outBounce,    /// Bounce out.
    inOutBounce,  /// Bounce in-out.
}

/// A type that describes how a tween should update.
enum TweenMode : ubyte {
    bomb, /// It stops updating when it reaches the beginning or end of the animation.
    loop, /// It returns to the beginning or end of the animation when it reaches the beginning or end of the animation.
    yoyo, /// It reverses the given delta time when it reaches the beginning or end of the animation.
}

/// A type representing relative points.
enum Hook : ubyte {
    topLeft,     /// The top left point.
    top,         /// The top point.
    topRight,    /// The top right point.
    left,        /// The left point.
    center,      /// The center point.
    right,       /// The right point.
    bottomLeft,  /// The bottom left point.
    bottom,      /// The bottom point.
    bottomRight, /// The bottom right point.
}

/// A set of 4 integer margins.
struct Margin {
    int left;   /// The left side.
    int top;    /// The top side.
    int right;  /// The right side.
    int bottom; /// The bottom side.

    @safe nothrow @nogc:

    /// Creates a maring with four different sides.
    this(int left, int top, int right, int bottom) {
        this.left = left;
        this.top = top;
        this.right = right;
        this.bottom = bottom;
    }

    /// Creates a maring with sides that have the same size.
    this(int left) {
        this(left, left, left, left);
    }
}

/// A RGBA color using ubytes.
struct Rgba {
    ubyte r; /// The R component of the color.
    ubyte g; /// The G component of the color.
    ubyte b; /// The B component of the color.
    ubyte a; /// The A component of the color.
    alias this = items;

    enum form   = "rgba";           /// The form of the color.
    enum zero   = Rgba(0, 0, 0, 0); /// The zero value of the color.
    enum one    = Rgba(1, 1, 1, 1); /// The one value of the color.
    enum length = 4;                /// The length of the color.

    @safe nothrow @nogc:

    pragma(inline, true) {
        this(ubyte r, ubyte g, ubyte b, ubyte a = 255) {
            this.r = r;
            this.g = g;
            this.b = b;
            this.a = a;
        }

        this(ubyte r) {
            this(r, r, r, 255);
        }

        @trusted
        ubyte[] items() {
            return (cast(ubyte*) &this)[0 .. length];
        }

        bool isZero() {
            return r == 0 && g == 0 && b == 0 && a == 0;
        }

        bool isOne() {
            return r == 1 && g == 1 && b == 1 && a == 1;
        }

        Rgba rrrr() {
            return Rgba(r, r, r, r);
        }

        Rgba gggg() {
            return Rgba(g, g, g, g);
        }

        Rgba bbbb() {
            return Rgba(b, b, b, b);
        }

        Rgba aaaa() {
            return Rgba(a, a, a, a);
        }

        /// Returns a color with just the alpha modified.
        Rgba alpha(ubyte value) {
            return Rgba(r, g, b, value);
        }
    }

    @trusted {
        ubyte min() {
            auto result = r;
            foreach (item; items.ptr[1 .. length]) if (item < result) result = item;
            return result;
        }

        ubyte max() {
            auto result = r;
            foreach (item; items.ptr[1 .. length]) if (item > result) result = item;
            return result;
        }
    }
}

/// A generic 2D vector.
struct GVec2(T) {
    T x = 0; /// The X component of the vector.
    T y = 0; /// The Y component of the vector.
    alias this = items;

    enum form   = "xy";    /// The form of the vector.
    enum zero   = This(0); /// The zero value of the vector.
    enum one    = This(1); /// The one value of the vector.
    enum length = 2;       /// The length of the vector.

    static if (T.sizeof > float.sizeof) {
        enum is64 = true;
        alias Float = double;
    } else {
        enum is64 = false;
        alias Float = float;
    }

    alias This = typeof(this);

    @safe nothrow @nogc:

    pragma(inline, true) {
        this(T x, T y) {
            this.x = x;
            this.y = y;
        }

        this(T x) {
            this(x, x);
        }

        @trusted
        T[] items() {
            return (cast(T*) &this)[0 .. length];
        }

        bool isZero() {
            return x == 0 && y == 0;
        }

        bool isOne() {
            return x == 1 && y == 1;
        }

        T chop() {
            return x;
        }

        This abs() {
            return This(x.abs, y.abs);
        }

        GVec2!T yx() {
            return This(y, x);
        }

        GVec2!T xx() {
            return This(x, x);
        }

        GVec2!T yy() {
            return This(y, y);
        }
    }

    Float magnitudeSquared() {
        return (x * x + y * y);
    }

    Float magnitude() {
        return (x * x + y * y).sqrt64;
    }

    Float distanceTo(This to) {
        return (to - this).magnitude;
    }

    static if (__traits(isFloating, T)) {
        GVec2!Float normalize() {
            auto m = magnitude;
            if (m == 0) return GVec2!Float();
            return GVec2!Float(x, y) / GVec2!Float(m);
        }

        GVec2!Float directionTo(This to) {
            return (GVec2!Float(to.x, to.y) - GVec2!Float(x, y)).normalize();
        }

        Float angle() {
            return atan264(y, x);
        }

        GVec2!Float rotate(T radians) {
            auto vsin = sin64(radians);
            auto vcos = cos64(radians);
            return GVec2!Float(x * vcos - y * vsin, x * vsin + y * vcos);
        }
    }

    pragma(inline, true) {
        This opBinary(string op)(This rhs) {
            return mixin(
                "This(cast(T)(x", op, "rhs.x),cast(T)(y", op, "rhs.y))"
            );
        }

        This opBinary(string op)(T rhs) {
            return opBinary!op(This(rhs));
        }

        This opBinaryRight(string op)(T lhs) {
            return This(lhs).opBinary!op(this);
        }

        This opUnary(string op : "-")() {
            return opBinary!"*"(-1);
        }

        void opOpAssign(string op)(This rhs) {
            this = opBinary!op(rhs);
        }

        void opOpAssign(string op)(T rhs) {
            return opOpAssign!op(This(rhs));
        }
    }

    @trusted {
        T min() {
            auto result = x;
            foreach (item; items.ptr[1 .. length]) if (item < result) result = item;
            return result;
        }

        T max() {
            auto result = x;
            foreach (item; items.ptr[1 .. length]) if (item > result) result = item;
            return result;
        }

        This _swizzleN(G)(const(G)[] args...) {
            if (args.length != length) assert(0, "Wrong swizzle length.");
            This result = void;
            foreach (i, arg; args) result.items.ptr[i] = items[arg];
            return result;
        }

        This _swizzleC(IStr args...) {
            if (args.length != length) assert(0, "Wrong swizzle length.");
            This result = void;
            foreach (i, arg; args) {
                auto hasBadArg = true;
                foreach (j, c; form) if (c == arg) {
                    result.items.ptr[i] = items.ptr[j];
                    hasBadArg = false;
                    break;
                }
                if (hasBadArg) assert(0, "Invalid swizzle component.");
            }
            return result;
        }

        This swizzle(G)(const(G)[] args...) {
            static if (is(G == char)) {
                return _swizzleC(args);
            } else {
                return _swizzleN(args);
            }
        }
    }
}

/// A generic 3D vector.
struct GVec3(T) {
    T x = 0; /// The X component of the vector.
    T y = 0; /// The Y component of the vector.
    T z = 0; /// The Z component of the vector.
    alias this = items;

    enum form   = "xyz";   /// The form of the vector.
    enum zero   = This(0); /// The zero value of the vector.
    enum one    = This(1); /// The one value of the vector.
    enum length = 3;       /// The length of the vector.

    static if (T.sizeof > float.sizeof) {
        enum is64 = true;
        alias Float = double;
    } else {
        enum is64 = false;
        alias Float = float;
    }

    alias This = typeof(this);

    @safe nothrow @nogc:

    pragma(inline, true) {
        this(T x, T y, T z) {
            this.x = x;
            this.y = y;
            this.z = z;
        }

        this(T x) {
            this(x, x, x);
        }

        this(GVec2!T xy, T z) {
            this(xy.x, xy.y, z);
        }

        @trusted
        T[] items() {
            return (cast(T*) &this)[0 .. length];
        }

        bool isZero() {
            return x == 0 && y == 0 && z == 0;
        }

        bool isOne() {
            return x == 1 && y == 1 && z == 1;
        }

        GVec2!T chop() {
            return GVec2!T(x, y);
        }

        This abs() {
            return This(x.abs, y.abs, z.abs);
        }

        GVec2!T yx() {
            return GVec2!T(y, x);
        }

        GVec2!T xx() {
            return GVec2!T(x, x);
        }

        GVec2!T yy() {
            return GVec2!T(y, y);
        }

        GVec2!T xy() {
            return GVec2!T(x, y);
        }

        GVec2!T yz() {
            return GVec2!T(y, z);
        }
    }

    Float magnitudeSquared() {
        return (x * x + y * y + z * z);
    }

    Float magnitude() {
        return (x * x + y * y + z * z).sqrt64;
    }

    Float distanceTo(This to) {
        return (to - this).magnitude;
    }

    static if (__traits(isFloating, T)) {
        GVec3!Float normalize() {
            auto m = magnitude;
            if (m == 0) return GVec3!Float();
            return GVec3!Float(x, y, z) / GVec3!Float(m);
        }

        GVec3!Float directionTo(This to) {
            return (to - this).normalize();
        }
    }

    pragma(inline, true) {
        This opBinary(string op)(This rhs) {
            return mixin(
                "This(cast(T)(x", op, "rhs.x),cast(T)(y", op, "rhs.y),cast(T)(z", op, "rhs.z))"
            );
        }

        This opBinary(string op)(T rhs) {
            return opBinary!op(This(rhs));
        }

        This opBinaryRight(string op)(T lhs) {
            return This(lhs).opBinary!op(this);
        }

        This opUnary(string op : "-")() {
            return opBinary!"*"(-1);
        }

        void opOpAssign(string op)(This rhs) {
            this = opBinary!op(rhs);
        }

        void opOpAssign(string op)(T rhs) {
            return opOpAssign!op(This(rhs));
        }
    }

    @trusted {
        T min() {
            auto result = x;
            foreach (item; items.ptr[1 .. length]) if (item < result) result = item;
            return result;
        }

        T max() {
            auto result = x;
            foreach (item; items.ptr[1 .. length]) if (item > result) result = item;
            return result;
        }

        This _swizzleN(G)(const(G)[] args...) {
            if (args.length != length) assert(0, "Wrong swizzle length.");
            This result = void;
            foreach (i, arg; args) result.items.ptr[i] = items[arg];
            return result;
        }

        This _swizzleC(IStr args...) {
            if (args.length != length) assert(0, "Wrong swizzle length.");
            This result = void;
            foreach (i, arg; args) {
                auto hasBadArg = true;
                foreach (j, c; form) if (c == arg) {
                    result.items.ptr[i] = items.ptr[j];
                    hasBadArg = false;
                    break;
                }
                if (hasBadArg) assert(0, "Invalid swizzle component.");
            }
            return result;
        }

        This swizzle(G)(const(G)[] args...) {
            static if (is(G == char)) {
                return _swizzleC(args);
            } else {
                return _swizzleN(args);
            }
        }
    }
}

/// A generic 4D vector.
struct GVec4(T) {
    T x = 0; /// The X component of the vector.
    T y = 0; /// The Y component of the vector.
    T z = 0; /// The Z component of the vector.
    T w = 0; /// The W component of the vector.
    alias this = items;

    enum form   = "xyzw";  /// The form of the vector.
    enum zero   = This(0); /// The zero value of the vector.
    enum one    = This(1); /// The one value of the vector.
    enum length = 4;       /// The length of the vector.

    static if (T.sizeof > float.sizeof) {
        enum is64 = true;
        alias Float = double;
    } else {
        enum is64 = false;
        alias Float = float;
    }

    alias This = typeof(this);

    @safe nothrow @nogc:

    pragma(inline, true) {
        this(T x, T y, T z, T w) {
            this.x = x;
            this.y = y;
            this.z = z;
            this.w = w;
        }

        this(T x) {
            this(x, x, x, x);
        }

        this(GVec2!T xy, GVec2!T zw) {
            this(xy.x, xy.y, zw.x, zw.y);
        }

        this(GVec3!T xyz, T w) {
            this(xyz.x, xyz.y, xyz.z, w);
        }

        @trusted
        T[] items() {
            return (cast(T*) &this)[0 .. length];
        }

        bool isZero() {
            return x == 0 && y == 0 && z == 0 && w == 0;
        }

        bool isOne() {
            return x == 1 && y == 1 && z == 1 && w == 1;
        }

        GVec3!T chop() {
            return GVec3!T(x, y, z);
        }

        This abs() {
            return This(x.abs, y.abs, z.abs, w.abs);
        }

        GVec2!T yx() {
            return GVec2!T(y, x);
        }

        GVec2!T xx() {
            return GVec2!T(x, x);
        }

        GVec2!T yy() {
            return GVec2!T(y, y);
        }

        GVec2!T xy() {
            return GVec2!T(x, y);
        }

        GVec2!T yz() {
            return GVec2!T(y, z);
        }
    }

    Float magnitudeSquared() {
        return (x * x + y * y + z * z + w * w);
    }

    Float magnitude() {
        return (x * x + y * y + z * z + w * w).sqrt64;
    }

    Float distanceTo(This to) {
        return (to - this).magnitude;
    }

    static if (__traits(isFloating, T)) {
        GVec4!Float normalize() {
            auto m = magnitude;
            if (m == 0) return GVec4!Float();
            return GVec4!Float(x, y, z, w) / GVec4!Float(m);
        }

        GVec4!Float directionTo(This to) {
            return (to - this).normalize();
        }
    }

    pragma(inline, true) {
        This opBinary(string op)(This rhs) {
            return mixin(
                "This(cast(T)(x", op, "rhs.x),cast(T)(y", op, "rhs.y),cast(T)(z", op, "rhs.z),cast(T)(w", op, "rhs.w))"
            );
        }

        This opBinary(string op)(T rhs) {
            return opBinary!op(This(rhs));
        }

        This opBinaryRight(string op)(T lhs) {
            return This(lhs).opBinary!op(this);
        }

        This opUnary(string op : "-")() {
            return opBinary!"*"(-1);
        }

        void opOpAssign(string op)(This rhs) {
            this = opBinary!op(rhs);
        }

        void opOpAssign(string op)(T rhs) {
            return opOpAssign!op(This(rhs));
        }
    }

    @trusted {
        T min() {
            auto result = x;
            foreach (item; items.ptr[1 .. length]) if (item < result) result = item;
            return result;
        }

        T max() {
            auto result = x;
            foreach (item; items.ptr[1 .. length]) if (item > result) result = item;
            return result;
        }

        This _swizzleN(G)(const(G)[] args...) {
            if (args.length != length) assert(0, "Wrong swizzle length.");
            This result = void;
            foreach (i, arg; args) result.items.ptr[i] = items[arg];
            return result;
        }

        This _swizzleC(IStr args...) {
            if (args.length != length) assert(0, "Wrong swizzle length.");
            This result = void;
            foreach (i, arg; args) {
                auto hasBadArg = true;
                foreach (j, c; form) if (c == arg) {
                    result.items.ptr[i] = items.ptr[j];
                    hasBadArg = false;
                    break;
                }
                if (hasBadArg) assert(0, "Invalid swizzle component.");
            }
            return result;
        }

        This swizzle(G)(const(G)[] args...) {
            static if (is(G == char)) {
                return _swizzleC(args);
            } else {
                return _swizzleN(args);
            }
        }
    }
}

/// A generic 2D rectangle.
struct GRect(P, S = P) if (P.sizeof >= S.sizeof) {
    GVec2!P position; /// The position of the rectangle.
    GVec2!S size;     /// The size of the rectangle.

    static if (P.sizeof > float.sizeof) {
        enum is64 = true;
        alias Float = double;
    } else {
        enum is64 = false;
        alias Float = float;
    }

    alias Position = P;
    alias Size     = S;
    alias This     = typeof(this);

    @safe nothrow @nogc:

    pragma(inline, true) {
        this(GVec2!P position, GVec2!S size) {
            this.position = position;
            this.size = size;
        }

        this(GVec2!S size) {
            this(GVec2!P(), size);
        }

        this(P x, P y, S w, S h) {
            this(GVec2!P(x, y), GVec2!S(w, h));
        }

        this(S w, S h) {
            this(GVec2!P(), GVec2!S(w, h));
        }

        this(GVec2!P position, S w, S h) {
            this(position, GVec2!S(w, h));
        }

        this(P x, P y, GVec2!S size) {
            this(GVec2!P(x, y), size);
        }

        static if (!is(P == S)) {
            this(GVec2!P position, GVec2!P size) {
                this.position = position;
                this.size.x = cast(S) size.x;
                this.size.y = cast(S) size.y;
            }

            this(GVec2!P size) {
                this(GVec2!P(), size);
            }

            this(P x, P y, P w, P h) {
                this(GVec2!P(x, y), GVec2!P(w, h));
            }

            this(P w, P h) {
                this(GVec2!P(), GVec2!P(w, h));
            }

            this(GVec2!P position, P w, P h) {
                this(position, GVec2!P(w, h));
            }

            this(P x, P y, GVec2!P size) {
                this(GVec2!P(x, y), size);
            }
        }

        /// The X position of the rectangle.
        @trusted
        ref P x() {
            return position.x;
        }

        /// The Y position of the rectangle.
        @trusted
        ref P y() {
            return position.y;
        }

        /// The width of the rectangle.
        @trusted
        ref S w() {
            return size.x;
        }

        /// The height of the rectangle.
        @trusted
        ref S h() {
            return size.y;
        }

        bool hasSize() {
            return size.x != 0 && size.y != 0;
        }

        This abs() {
            return This(position.abs, size.abs);
        }
    }

    GVec2!P origin(Hook hook) {
        static if (__traits(isFloating, P)) {
            final switch (hook) {
                case Hook.topLeft: return GVec2!P();
                case Hook.top: return size * GVec2!P(0.5f, 0.0f);
                case Hook.topRight: return size * GVec2!P(1.0f, 0.0f);
                case Hook.left: return size * GVec2!P(0.0f, 0.5f);
                case Hook.center: return size * GVec2!P(0.5f, 0.5f);
                case Hook.right: return size * GVec2!P(1.0f, 0.5f);
                case Hook.bottomLeft: return size * GVec2!P(0.0f, 1.0f);
                case Hook.bottom: return size * GVec2!P(0.5f, 1.0f);
                case Hook.bottomRight: return size;
            }
        } else {
            auto temp = GRect!Float(cast(Float) position.x, cast(Float) position.y, cast(Float) size.x, cast(Float) size.y).origin(hook);
            return GVec2!P(cast(P) temp.x, cast(P) temp.y);
        }
    }

    GVec2!P point(Hook hook) {
        return position + origin(hook);
    }

    GVec2!P topLeftPoint() {
        return point(Hook.topLeft);
    }

    GVec2!P topPoint() {
        return point(Hook.top);
    }

    GVec2!P topRightPoint() {
        return point(Hook.topRight);
    }

    GVec2!P leftPoint() {
        return point(Hook.left);
    }

    GVec2!P centerPoint() {
        return point(Hook.center);
    }

    GVec2!P rightPoint() {
        return point(Hook.right);
    }

    GVec2!P bottomLeftPoint() {
        return point(Hook.bottomLeft);
    }

    GVec2!P bottomPoint() {
        return point(Hook.bottom);
    }

    GVec2!P bottomRightPoint() {
        return point(Hook.bottomRight);
    }

    This area(Hook hook) {
        return This(position - origin(hook), size,);
    }

    This centerArea() {
        return area(Hook.center);
    }

    void fix() {
        if (size.x < 0) {
            position.x = cast(P) (position.x + size.x);
            size.x = cast(S) (-size.x);
        }
        if (size.y < 0) {
            position.y = cast(P) (position.y + size.y);
            size.y = cast(S) (-size.y);
        }
    }

    bool hasPoint(GVec2!P point) {
        return (
            point.x >= position.x &&
            point.x < position.x + size.x &&
            point.y >= position.y &&
            point.y < position.y + size.y
        );
    }

    bool hasIntersection(This area) {
        return (
            position.x + size.x > area.position.x &&
            position.x < area.position.x + area.size.x &&
            position.y + size.y > area.position.y &&
            position.y < area.position.y + area.size.y
        );
    }

    This intersection(This area) {
        auto maxX = max(position.x, area.position.x);
        auto maxY = max(position.y, area.position.y);
        return This(
            maxX,
            maxY,
            cast(S) max(0, min(position.x + size.x, area.position.x + area.size.x) - maxX),
            cast(S) max(0, min(position.y + size.y, area.position.y + area.size.y) - maxY),
        );
    }

    This merger(This area) {
        auto minX = min(position.x, area.position.x);
        auto minY = min(position.y, area.position.y);
        return This(
            minX,
            minY,
            cast(S) (max(position.x + size.x, area.position.x + area.size.x) - minX),
            cast(S) (max(position.y + size.y, area.position.y + area.size.y) - minY),
        );
    }

    P sliceX(P areaCount, P spacing = 0) {
        if (areaCount <= 1) return cast(P) size.x;
        return cast(P) ((size.x - (spacing * (areaCount - 1))) / areaCount);
    }

    P sliceY(P areaCount, P spacing = 0) {
        if (areaCount <= 1) return cast(P) size.y;
        return cast(P) ((size.y - (spacing * (areaCount - 1))) / areaCount);
    }

    This addLeft(P amount) {
        position.x -= amount;
        size.x += amount;
        return This(position.x, position.y, cast(S) amount, size.y);
    }

    This addRight(P amount) {
        auto x = cast(P) (position.x + size.x);
        size.x += amount;
        return This(x, position.y, cast(S) amount, size.y);
    }

    This addTop(P amount) {
        position.y -= amount;
        size.y += amount;
        return This(position.x, position.y, size.x, cast(S) amount);
    }

    This addBottom(P amount) {
        auto y = cast(P) (position.y + size.y);
        size.y += amount;
        return This(position.x, y, size.x, cast(S) amount);
    }

    This subLeft(P amount, P spacing = 0) {
        auto x = position.x;
        auto move = cast(P) (amount + spacing);
        position.x = cast(P) min(position.x + move, position.x + size.x);
        if (position.x < x) position.x = x + move; // Overflow fix.
        size.x = cast(S) max(size.x - move, 0);
        return This(x, position.y, cast(S) amount, size.y);
    }

    This subRight(P amount, P spacing = 0) {
        auto move = cast(P) (amount + spacing);
        size.x = cast(S) max(size.x - move, 0);
        return This(cast(P) (position.x + size.x + (size.x ? spacing : 0)), position.y, cast(S) amount, size.y);
    }

    This subTop(P amount, P spacing = 0) {
        auto y = position.y;
        auto move = cast(P) (amount + spacing);
        position.y = cast(P) min(position.y + move, position.y + size.y);
        if (position.y < y) position.y = y + move; // Overflow fix.
        size.y = cast(S) max(size.y - move, 0);
        return This(position.x, y, size.x, cast(S) amount);
    }

    This subBottom(P amount, P spacing = 0) {
        auto move = cast(P) (amount + spacing);
        size.y = cast(S) max(size.y - move, 0);
        return This(position.x, cast(P) (position.y + size.y + (size.y ? spacing : 0)), size.x, cast(S) amount);
    }

    This addLeftRight(P amount) {
        this.addLeft(amount);
        this.addRight(amount);
        return this;
    }

    This addTopBottom(P amount) {
        this.addTop(amount);
        this.addBottom(amount);
        return this;
    }

    This addAll(P amount) {
        this.addLeftRight(amount);
        this.addTopBottom(amount);
        return this;
    }

    This subLeftRight(P amount) {
        this.subLeft(amount);
        this.subRight(amount);
        return this;
    }

    This subTopBottom(P amount) {
        this.subTop(amount);
        this.subBottom(amount);
        return this;
    }

    This subAll(P amount) {
        this.subLeftRight(amount);
        this.subTopBottom(amount);
        return this;
    }
}

/// A generic 2D Circle.
struct GCirc(T) {
    GVec2!T position; /// The position of the circle.
    T radius = 0;     /// The radius of the circle.

    static if (T.sizeof > float.sizeof) {
        enum is64 = true;
        alias Float = double;
    } else {
        enum is64 = false;
        alias Float = float;
    }

    @safe nothrow @nogc:

    pragma(inline, true) {
        this(GVec2!T position, T radius) {
            this.position = position;
            this.radius = radius;
        }

        this(T x, T y, T radius) {
            this(GVec2!T(x, y), radius);
        }

        this(T radius) {
            this(GVec2!T(), radius);
        }

        /// The X position of the circle.
        @trusted
        ref T x() {
            return position.x;
        }

        /// The Y position of the circle.
        @trusted
        ref T y() {
            return position.y;
        }

        /// The radius of the circle.
        @trusted
        ref T r() {
            return radius;
        }

        bool hasSize() {
            return radius != 0;
        }

        GCirc!T abs() {
            return GCirc!T(position.abs, radius.abs);
        }
    }
}

/// A generic 2D Line.
struct GLine(T) {
    GVec2!T a; /// The start point of the line.
    GVec2!T b; /// The end point of the line.

    @safe nothrow @nogc:

    pragma(inline, true) {
        this(GVec2!T a, GVec2!T b) {
            this.a = a;
            this.b = b;
        }

        this(T ax, T ay, T bx, T by) {
            this(GVec2!T(ax, ay), GVec2!T(bx, by));
        }

        this(GVec2!T a, T bx, T by) {
            this(a, GVec2!T(bx, by));
        }

        this(T ax, T ay, GVec2!T b) {
            this(GVec2!T(ax, ay), b);
        }

        @trusted
        ref T x1() {
            return a.x;
        }

        @trusted
        ref T y1() {
            return a.y;
        }

        @trusted
        ref T x2() {
            return b.x;
        }

        @trusted
        ref T y2() {
            return b.y;
        }

        GLine!T abs() {
            return GLine!T(a.abs, b.abs);
        }
    }
}

/// Handles the transition between two values over a specified duration.
struct GTween(T) {
    T a;                   /// Start value.
    T b;                   /// End value.
    float time = 0.0f;     /// Current time in seconds.
    float duration = 0.0f; /// Duration of the tween in seconds.
    TweenMode mode;        /// How the tween behaves when reaching its limits.
    Easing type;           /// Easing function used for interpolation.
    bool isYoyoing;        /// True if the tween is currently reversing direction (for yoyo mode).

    @safe nothrow @nogc:

    /// Creates a new tween.
    this(T a, T b, float duration, TweenMode mode = TweenMode.bomb, Easing type = Easing.linear) {
        this.a = a;
        this.b = b;
        this.duration = duration;
        this.mode = mode;
        this.type = type;
    }

    /// Returns true if time is at the start (0.0).
    /// Useful when using `TweenMode.bomb`.
    bool isAtStart() {
        return time == 0.0f;
    }

    /// Returns true if time is at the end (duration).
    /// Useful when using `TweenMode.bomb`.
    bool isAtEnd() {
        return time >= duration;
    }

    /// Returns the current interpolated value between `a` and `b`.
    T now() {
        if (time <= 0.0f) {
            return a;
        } else if (time >= duration) {
            return b;
        } else {
            return a.lerp(b, easing(type)(progress));
        }
    }

    /// Advances the tween by the given delta time and returns the current value.
    T update(float delta) {
        setTime(time + (isYoyoing ? -delta : delta));
        return now;
    }

    /// Resets the tween to the start and returns the current value.
    T reset() {
        isYoyoing = false;
        setTime(0.0f);
        return now;
    }

    /// Returns the current progress (between 0.0 to 1.0).
    float progress() {
        return duration == 0.0f ? 0.0f : time / duration;
    }

    /// Sets the progress to a specific value (between 0.0 to 1.0).
    void setProgress(float value) {
        time = duration * clamp(value, 0.0f, 1.0f);
    }

    /// Sets the current time and applies the tween mode rules.
    void setTime(float value) {
        final switch (mode) {
            case TweenMode.bomb:
                time = clamp(value, 0.0f, duration);
                break;
            case TweenMode.loop:
                time = wrap(value, 0.0f, duration);
                break;
            case TweenMode.yoyo:
                time = clamp(value, 0.0f, duration);
                if (value < 0.0f) {
                    isYoyoing = false;
                } else if (value > duration) {
                    isYoyoing = true;
                }
                break;
        }
    }
}

/// Handles the transition between two boolean states.
struct SmoothToggle {
    float progress = 0.0f; /// Current progress, between 0.0 and 1.0 (inclusive).
    bool state;            /// Current target state.

    @safe nothrow @nogc:

    /// Creates a new toggle.
    this(bool state) {
        this.state = state;
        this.progress = state ? 1.0f : 0.0f;
    }

    /// Returns true if progress is at the start (0.0).
    bool isAtStart() {
        return progress == 0.0f;
    }

    /// Returns true if progress is at the end (1.0).
    bool isAtEnd() {
        return progress == 1.0f;
    }

    /// Returns true if progress is not at the start (0.0) or the end (1.0).
    bool isActive() {
        return progress != 0.0f && progress != 1.0f;
    }

    /// Returns the current progress (between 0.0 and 1.0).
    float now() {
        if (progress <= 0.0f) {
            return 0.0f;
        } else if (progress >= 1.0f) {
            return 1.0f;
        } else {
            return progress;
        }
    }

    /// Advances the progress toward the current state.
    /// Returns the updated progress.
    float update(float delta) {
        return progress.followState(state, delta);
    }

    /// Resets the progress to 0.0.
    /// Returns the updated progress.
    float reset() {
        setProgress(0.0f);
        return now;
    }

    /// Sets the progress to the given value (clamped).
    void setProgress(float value) {
        progress = clamp(value, 0.0f, 1.0f);
    }

    /// Toggles the target state.
    /// Returns the new state.
    bool toggle() {
        state = !state;
        return state;
    }

    /// Toggles the state and instantly sets progress to match.
    /// Returns the new state.
    bool toggleSnap() {
        state = !state;
        progress = state ? 1.0f : 0.0f;
        return state;
    }
}

pragma(inline, true) @trusted {
    /// Returns `x` wrapped to the range [`a`, `b`], wrapping around when out of bounds.
    T wrap(T)(T x, T a, T b) {
        T result = void;
        auto range = cast(T) (b - a);
        if (range == 0) return a; // Nothing to wrap around, and dividing by zero would give NaN or crash.
        static if (__traits(isUnsigned, T)) {
            result = cast(T) wrap!long(x, a, b);
        } else static if (__traits(isFloating, T)) {
            result = fmod64(x - a, range);
            if (result < 0) result += range;
            result += a;
        } else {
            result = cast(T) ((x - a) % range);
            if (result < 0) result += range;
            result += a;
        }
        return result;
    }

    // TODO: Look at this again because I feel it returns weird values sometimes.
    /// Returns `x` rounded to the nearest multiple of `step`.
    T snap(T)(T x, T step) {
        static if (__traits(isFloating, T)) {
            return (x / step).round() * step;
        } else {
            return cast(T) snap!double(cast(double) x, cast(double) step).round();
        }
    }

    /// Returns the floating-point remainder of `x / y`.
    float fmod(float x, float y) {
        return stdc_fmodf(x, y);
    }

    /// Returns the floating-point remainder of `x / y`.
    double fmod64(double x, double y) {
        return stdc_fmod(x, y);
    }

    /// Returns the IEEE 754 floating-point remainder of `x / y`.
    float remainder(float x, float y) {
        return stdc_remainderf(x, y);
    }

    /// Returns the IEEE 754 floating-point remainder of `x / y`.
    double remainder64(double x, double y) {
        return stdc_remainder(x, y);
    }

    /// Returns Euler's number `e` raised to the power of `x`.
    float exp(float x) {
        return stdc_expf(x);
    }

    /// Returns Euler's number `e` raised to the power of `x`.
    double exp64(double x) {
        return stdc_exp(x);
    }

    /// Returns `2` raised to the power of `x`.
    float exp2(float x) {
        return stdc_exp2f(x);
    }

    /// Returns `2` raised to the power of `x`.
    double exp264(double x) {
        return stdc_exp2(x);
    }

    /// Returns the natural logarithm of `x`.
    float log(float x) {
        return stdc_logf(x);
    }

    /// Returns the natural logarithm of `x`.
    double log64(double x) {
        return stdc_log(x);
    }

    /// Returns the base-10 logarithm of `x`.
    float log10(float x) {
        return stdc_log10f(x);
    }

    /// Returns the base-10 logarithm of `x`.
    double log1064(double x) {
        return stdc_log10(x);
    }

    /// Returns the base-2 logarithm of `x`.
    float log2(float x) {
        return stdc_log2f(x);
    }

    /// Returns the base-2 logarithm of `x`.
    double log264(double x) {
        return stdc_log2(x);
    }

    /// Returns `base` raised to the power of `exponent`.
    float pow(float base, float exponent) {
        return stdc_powf(base, exponent);
    }

    /// Returns `base` raised to the power of `exponent`.
    double pow64(double base, double exponent) {
        return stdc_pow(base, exponent);
    }

    /// Returns the angle between the positive x-axis and the point (`x`, `y`).
    float atan2(float y, float x) {
        return stdc_atan2f(y, x);
    }

    /// Returns the angle between the positive x-axis and the point (`x`, `y`).
    double atan264(double y, double x) {
        return stdc_atan2(y, x);
    }

    /// Returns `x` unchanged.
    float roundNothing(float x) {
        return x;
    }

    /// Returns `x` unchanged.
    double roundNothing64(double x) {
        return x;
    }

    /// Returns the floor of `x`.
    float floor(float x) {
        return stdc_floorf(x);
    }

    /// Returns the floor of `x`.
    double floor64(double  x) {
        return stdc_floor(x);
    }

    /// Returns the floor of `x`.
    Vec2 floor(Vec2 x) {
        return Vec2(x.x.floor, x.y.floor);
    }

    /// Returns the floor of `x`.
    Vec3 floor(Vec3 x) {
        return Vec3(x.x.floor, x.y.floor, x.z.floor);
    }

    /// Returns the floor of `x`.
    Vec4 floor(Vec4 x) {
        return Vec4(x.x.floor, x.y.floor, x.z.floor, x.w.floor);
    }

    /// Returns the floor of `x`.
    DVec2 floor(DVec2 x) {
        return DVec2(x.x.floor64, x.y.floor64);
    }

    /// Returns the floor of `x`.
    DVec3 floor(DVec3 x) {
        return DVec3(x.x.floor64, x.y.floor64, x.z.floor64);
    }

    /// Returns the floor of `x`.
    DVec4 floor(DVec4 x) {
        return DVec4(x.x.floor64, x.y.floor64, x.z.floor64, x.w.floor64);
    }

    /// Returns the floor of `x`.
    Rect floor(Rect x) {
        return Rect(x.position.floor, x.size.floor);
    }

    /// Returns the floor of `x`.
    Circ floor(Circ x) {
        return Circ(x.position.floor, x.radius.floor);
    }

    /// Returns the floor of `x`.
    Line floor(Line x) {
        return Line(x.a.floor, x.b.floor);
    }

    /// Returns the nearest integer to `x`.
    float round(float x) {
        return stdc_roundf(x);
    }

    /// Returns the nearest integer to `x`.
    double round64(double x) {
        return stdc_round(x);
    }

    /// Returns the nearest integer to `x`.
    Vec2 round(Vec2 x) {
        return Vec2(x.x.round, x.y.round);
    }

    /// Returns the nearest integer to `x`.
    Vec3 round(Vec3 x) {
        return Vec3(x.x.round, x.y.round, x.z.round);
    }

    /// Returns the nearest integer to `x`.
    Vec4 round(Vec4 x) {
        return Vec4(x.x.round, x.y.round, x.z.round, x.w.round);
    }

    /// Returns the nearest integer to `x`.
    DVec2 round(DVec2 x) {
        return DVec2(x.x.round64, x.y.round64);
    }

    /// Returns the nearest integer to `x`.
    DVec3 round(DVec3 x) {
        return DVec3(x.x.round64, x.y.round64, x.z.round64);
    }

    /// Returns the nearest integer to `x`.
    DVec4 round(DVec4 x) {
        return DVec4(x.x.round64, x.y.round64, x.z.round64, x.w.round64);
    }

    /// Returns the nearest integer to `x`.
    Rect round(Rect x) {
        return Rect(x.position.round, x.size.round);
    }

    /// Returns the nearest integer to `x`.
    Circ round(Circ x) {
        return Circ(x.position.round, x.radius.round);
    }

    /// Returns the nearest integer to `x`.
    Line round(Line x) {
        return Line(x.a.round, x.b.round);
    }

    /// Returns the ceiling of `x`.
    float ceil(float x) {
        return stdc_ceilf(x);
    }

    /// Returns the ceiling of `x`.
    double ceil64(double x) {
        return stdc_ceil(x);
    }

    /// Returns the ceiling of `x`.
    Vec2 ceil(Vec2 x) {
        return Vec2(x.x.ceil, x.y.ceil);
    }

    /// Returns the ceiling of `x`.
    Vec3 ceil(Vec3 x) {
        return Vec3(x.x.ceil, x.y.ceil, x.z.ceil);
    }

    /// Returns the ceiling of `x`.
    Vec4 ceil(Vec4 x) {
        return Vec4(x.x.ceil, x.y.ceil, x.z.ceil, x.w.ceil);
    }

    /// Returns the ceiling of `x`.
    DVec2 ceil(DVec2 x) {
        return DVec2(x.x.ceil64, x.y.ceil64);
    }

    /// Returns the ceiling of `x`.
    DVec3 ceil(DVec3 x) {
        return DVec3(x.x.ceil64, x.y.ceil64, x.z.ceil64);
    }

    /// Returns the ceiling of `x`.
    DVec4 ceil(DVec4 x) {
        return DVec4(x.x.ceil64, x.y.ceil64, x.z.ceil64, x.w.ceil64);
    }

    /// Returns the ceiling of `x`.
    Rect ceil(Rect x) {
        return Rect(x.position.ceil, x.size.ceil);
    }

    /// Returns the ceiling of `x`.
    Circ ceil(Circ x) {
        return Circ(x.position.ceil, x.radius.ceil);
    }

    /// Returns the ceiling of `x`.
    Line ceil(Line x) {
        return Line(x.a.ceil, x.b.ceil);
    }

    /// Applies the specified `type` of rounding to `x`.
    float applyRounding(float x, Rounding type) {
        return rounding(type)(x);
    }

    /// Applies the specified `type` of rounding to `x`.
    double applyRounding64(double x, Rounding type) {
        return rounding64(type)(x);
    }

    /// Applies the specified `type` of rounding to `x`.
    Vec2 applyRounding(Vec2 x, Rounding type) {
        final switch (type) {
            case Rounding.none:  return x;
            case Rounding.floor: return x.floor;
            case Rounding.round: return x.round;
            case Rounding.ceil:  return x.ceil;
        }
    }

    /// Applies the specified `type` of rounding to `x`.
    Vec3 applyRounding(Vec3 x, Rounding type) {
        final switch (type) {
            case Rounding.none:  return x;
            case Rounding.floor: return x.floor;
            case Rounding.round: return x.round;
            case Rounding.ceil:  return x.ceil;
        }
    }

    /// Applies the specified `type` of rounding to `x`.
    Vec4 applyRounding(Vec4 x, Rounding type) {
        final switch (type) {
            case Rounding.none:  return x;
            case Rounding.floor: return x.floor;
            case Rounding.round: return x.round;
            case Rounding.ceil:  return x.ceil;
        }
    }

    /// Applies the specified `type` of rounding to `x`.
    DVec2 applyRounding(DVec2 x, Rounding type) {
        final switch (type) {
            case Rounding.none:  return x;
            case Rounding.floor: return x.floor;
            case Rounding.round: return x.round;
            case Rounding.ceil:  return x.ceil;
        }
    }

    /// Applies the specified `type` of rounding to `x`.
    DVec3 applyRounding(DVec3 x, Rounding type) {
        final switch (type) {
            case Rounding.none:  return x;
            case Rounding.floor: return x.floor;
            case Rounding.round: return x.round;
            case Rounding.ceil:  return x.ceil;
        }
    }

    /// Applies the specified `type` of rounding to `x`.
    DVec4 applyRounding(DVec4 x, Rounding type) {
        final switch (type) {
            case Rounding.none:  return x;
            case Rounding.floor: return x.floor;
            case Rounding.round: return x.round;
            case Rounding.ceil:  return x.ceil;
        }
    }

    /// Applies the specified `type` of rounding to `x`.
    Rect applyRounding(Rect x, Rounding type) {
        final switch (type) {
            case Rounding.none:  return x;
            case Rounding.floor: return x.floor;
            case Rounding.round: return x.round;
            case Rounding.ceil:  return x.ceil;
        }
    }

    /// Applies the specified `type` of rounding to `x`.
    Circ applyRounding(Circ x, Rounding type) {
        final switch (type) {
            case Rounding.none:  return x;
            case Rounding.floor: return x.floor;
            case Rounding.round: return x.round;
            case Rounding.ceil:  return x.ceil;
        }
    }

    /// Applies the specified `type` of rounding to `x`.
    Line applyRounding(Line x, Rounding type) {
        final switch (type) {
            case Rounding.none:  return x;
            case Rounding.floor: return x.floor;
            case Rounding.round: return x.round;
            case Rounding.ceil:  return x.ceil;
        }
    }

    /// Returns the square root of `x`.
    float sqrt(float x) {
        return stdc_sqrtf(x);
    }

    /// Returns the square root of `x`.
    double sqrt64(double x) {
        return stdc_sqrt(x);
    }

    /// Returns the sine of `x`.
    float sin(float x) {
        return stdc_sinf(x);
    }

    /// Returns the sine of `x`.
    double sin64(double x) {
        return stdc_sin(x);
    }

    /// Returns the cosine of `x`.
    float cos(float x) {
        return stdc_cosf(x);
    }

    /// Returns the cosine of `x`.
    double cos64(double x) {
        return stdc_cos(x);
    }

    /// Returns the tangent of `x`.
    float tan(float x) {
        return stdc_tanf(x);
    }

    /// Returns the tangent of `x`.
    double tan64(double x) {
        return stdc_tan(x);
    }

    /// Returns the arcsine of `x`.
    float asin(float x) {
        return stdc_asinf(x);
    }

    /// Returns the arcsine of `x`.
    double asin64(double x) {
        return stdc_asin(x);
    }

    /// Returns the arccosine of `x`.
    float acos(float x) {
        return stdc_acosf(x);
    }

    /// Returns the arccosine of `x`.
    double acos64(double x) {
        return stdc_acos(x);
    }

    /// Returns the arctangent of `x`.
    float atan(float x) {
        return stdc_atanf(x);
    }

    /// Returns the arctangent of `x`.
    double atan64(double x) {
        return stdc_atan(x);
    }

    /// Returns the linear interpolation between `from` and `to` by `weight`.
    /// A weight of 0 returns `from`, a weight of 1 returns `to`.
    float lerp(float from, float to, float weight) {
        return from + (to - from) * weight;
    }

    /// Returns the linear interpolation between `from` and `to` by `weight`.
    /// A weight of 0 returns `from`, a weight of 1 returns `to`.
    double lerp64(double from, double to, double weight) {
        return from + (to - from) * weight;
    }

    /// Returns the smooth interpolation between `from` and `to` by `weight` using a cubic curve.
    /// Eases in and out, with zero first-order derivatives at both endpoints.
    float smoothstep(float from, float to, float weight) {
        auto v = weight * weight * (3.0f - 2.0f * weight);
        return (to * v) + (from * (1.0f - v));
    }

    /// Returns the smooth interpolation between `from` and `to` by `weight` using a cubic curve.
    /// Eases in and out, with zero first-order derivatives at both endpoints.
    double smoothstep64(double from, double to, double weight) {
        auto v = weight * weight * (3.0 - 2.0 * weight);
        return (to * v) + (from * (1.0 - v));
    }

    /// Returns the smoother interpolation between `from` and `to` by `weight` using a quintic curve.
    /// Eases in and out, with zero first and second-order derivatives at both endpoints.
    float smootherstep(float from, float to, float weight) {
        auto v = weight * weight * weight * (weight * (weight * 6.0f - 15.0f) + 10.0f);
        return (to * v) + (from * (1.0f - v));
    }

    /// Returns the smoother interpolation between `from` and `to` by `weight` using a quintic curve.
    /// Eases in and out, with zero first and second-order derivatives at both endpoints.
    double smootherstep64(double from, double to, double weight) {
        auto v = weight * weight * weight * (weight * (weight * 6.0 - 15.0) + 10.0);
        return (to * v) + (from * (1.0 - v));
    }

    /// Easing function with no acceleration. Returns `x` unchanged.
    float easeLinear(float x) {
        return x;
    }

    /// Easing function that starts slow and accelerates using a sine curve.
    float easeInSine(float x) {
        return 1.0f - cos((x * pi) / 2.0f);
    }

    /// Easing function that starts fast and decelerates using a sine curve.
    float easeOutSine(float x) {
        return sin((x * pi) / 2.0f);
    }

    /// Easing function that accelerates then decelerates using a sine curve.
    float easeInOutSine(float x) {
        return -(cos(pi * x) - 1.0f) / 2.0f;
    }

    /// Easing function that starts slow and accelerates using a cubic curve.
    float easeInCubic(float x) {
        return x * x * x;
    }

    /// Easing function that starts fast and decelerates using a cubic curve.
    float easeOutCubic(float x) {
        return 1.0f - pow(1.0f - x, 3.0f);
    }

    /// Easing function that accelerates then decelerates using a cubic curve.
    float easeInOutCubic(float x) {
        return x < 0.5f ? 4.0f * x * x * x : 1.0f - pow(-2.0f * x + 2.0f, 3.0f) / 2.0f;
    }

    /// Easing function that starts slow and accelerates using a quintic curve.
    float easeInQuint(float x) {
        return x * x * x * x * x;
    }

    /// Easing function that starts fast and decelerates using a quintic curve.
    float easeOutQuint(float x) {
        return 1.0f - pow(1.0f - x, 5.0f);
    }

    /// Easing function that accelerates then decelerates using a quintic curve.
    float easeInOutQuint(float x) {
        return x < 0.5f ? 16.0f * x * x * x * x * x : 1.0f - pow(-2.0f * x + 2.0f, 5.0f) / 2.0f;
    }

    /// Easing function that starts slow and accelerates along a circular arc.
    float easeInCirc(float x) {
        return 1.0f - sqrt(1.0f - pow(x, 2.0f));
    }

    /// Easing function that starts fast and decelerates along a circular arc.
    float easeOutCirc(float x) {
        return sqrt(1.0f - pow(x - 1.0f, 2.0f));
    }

    /// Easing function that accelerates then decelerates along a circular arc.
    float easeInOutCirc(float x) {
        return x < 0.5f
            ? (1.0f - sqrt(1.0f - pow(2.0f * x, 2.0f))) / 2.0f
            : (sqrt(1.0f - pow(-2.0f * x + 2.0f, 2.0f)) + 1.0f) / 2.0f;
    }

    /// Easing function that overshoots the start with an elastic spring effect.
    float easeInElastic(float x) {
        enum c4 = (2.0f * pi) / 3.0f;
        return x == 0.0f
            ? 0.0f
            : x == 1.0f
            ? 1.0f
            : -pow(2.0f, 10.0f * x - 10.0f) * sin((x * 10.0f - 10.75f) * c4);
    }

    /// Easing function that overshoots the end with an elastic spring effect.
    float easeOutElastic(float x) {
        enum c4 = (2.0f * pi) / 3.0f;
        return x == 0.0f
            ? 0.0f
            : x == 1.0f
            ? 1.0f
            : pow(2.0f, -10.0f * x) * sin((x * 10.0f - 0.75f) * c4) + 1.0f;
    }

    /// Easing function that overshoots both ends with an elastic spring effect.
    float easeInOutElastic(float x) {
        enum c5 = (2.0f * pi) / 4.5f;
        return x == 0.0f
            ? 0.0f
            : x == 1.0f
            ? 1.0f
            : x < 0.5f
            ? -(pow(2.0f, 20.0f * x - 10.0f) * sin((20.0f * x - 11.125f) * c5)) / 2.0f
            : (pow(2.0f, -20.0f * x + 10.0f) * sin((20.0f * x - 11.125f) * c5)) / 2.0f + 1.0f;
    }

    /// Easing function that starts slow and accelerates using a quadratic curve.
    float easeInQuad(float x) {
        return x * x;
    }

    /// Easing function that starts fast and decelerates using a quadratic curve.
    float easeOutQuad(float x) {
        return 1.0f - (1.0f - x) * (1.0f - x);
    }

    /// Easing function that accelerates then decelerates using a quadratic curve.
    float easeInOutQuad(float x) {
        return x < 0.5f ? 2.0f * x * x : 1.0f - pow(-2.0f * x + 2.0f, 2.0f) / 2.0f;
    }

    /// Easing function that starts slow and accelerates using a quartic curve.
    float easeInQuart(float x) {
        return x * x * x * x;
    }

    /// Easing function that starts fast and decelerates using a quartic curve.
    float easeOutQuart(float x) {
        return 1.0f - pow(1.0f - x, 4.0f);
    }

    /// Easing function that accelerates then decelerates using a quartic curve.
    float easeInOutQuart(float x) {
        return x < 0.5f ? 8.0f * x * x * x * x : 1.0f - pow(-2.0f * x + 2.0f, 4.0f) / 2.0f;
    }

    /// Easing function that starts slow and accelerates exponentially.
    float easeInExpo(float x) {
        return x == 0.0f ? 0.0f : pow(2.0f, 10.0f * x - 10.0f);
    }

    /// Easing function that starts fast and decelerates exponentially.
    float easeOutExpo(float x) {
        return x == 1.0f ? 1.0f : 1.0f - pow(2.0f, -10.0f * x);
    }

    /// Easing function that accelerates then decelerates exponentially.
    float easeInOutExpo(float x) {
        return x == 0.0f
            ? 0.0f
            : x == 1.0f
            ? 1.0f
            : x < 0.5f ? pow(2.0f, 20.0f * x - 10.0f) / 2.0f
            : (2.0f - pow(2.0f, -20.0f * x + 10.0f)) / 2.0f;
    }

    /// Easing function that pulls back slightly before accelerating forward.
    float easeInBack(float x) {
        enum c1 = 1.70158f;
        enum c3 = c1 + 1.0f;
        return c3 * x * x * x - c1 * x * x;
    }

    /// Easing function that overshoots the target before settling.
    float easeOutBack(float x) {
        enum c1 = 1.70158f;
        enum c3 = c1 + 1.0f;
        return 1.0f + c3 * pow(x - 1.0f, 3.0f) + c1 * pow(x - 1.0f, 2.0f);
    }

    /// Easing function that pulls back at the start and overshoots at the end.
    float easeInOutBack(float x) {
        enum c1 = 1.70158f;
        enum c2 = c1 * 1.525f;
        return x < 0.5f
            ? (pow(2.0f * x, 2.0f) * ((c2 + 1.0f) * 2.0f * x - c2)) / 2.0f
            : (pow(2.0f * x - 2.0f, 2.0f) * ((c2 + 1.0f) * (x * 2.0f - 2.0f) + c2) + 2.0f) / 2.0f;
    }

    /// Easing function that starts with a bouncing effect before reaching the target.
    float easeInBounce(float x) {
        return 1.0f - easeOutBounce(1.0f - x);
    }

    /// Easing function that ends with a bouncing effect after reaching the target.
    float easeOutBounce(float x) {
        enum n1 = 7.5625f;
        enum d1 = 2.75f;
        return (x < 1.0f / d1)
            ? n1 * x * x
            : (x < 2.0f / d1)
            ? n1 * (x -= 1.5f / d1) * x + 0.75f
            : (x < 2.5f / d1)
            ? n1 * (x -= 2.25f / d1) * x + 0.9375f
            : n1 * (x -= 2.625f / d1) * x + 0.984375f;
    }

    /// Easing function that bounces at both the start and end.
    float easeInOutBounce(float x) {
        return x < 0.5f
            ? (1.0f - easeOutBounce(1.0f - 2.0f * x)) / 2.0f
            : (1.0f + easeOutBounce(2.0f * x - 1.0f)) / 2.0f;
    }

    /// Returns true if `a` and `b` are within `localEpsilon` of each other.
    bool fequals(float a, float b, float localEpsilon = epsilon) {
        return abs(a - b) < localEpsilon;
    }

    /// Returns true if `a` and `b` are within `localEpsilon` of each other.
    bool fequals64(double a, double b, double localEpsilon = epsilon) {
        return abs(a - b) < localEpsilon;
    }

    /// Returns true if all components of `a` and `b` are within `localEpsilon` of each other.
    bool fequals(Vec2 a, Vec2 b, float localEpsilon = epsilon) {
        return fequals(a.x, b.x, localEpsilon) && fequals(a.y, b.y, localEpsilon);
    }

    /// Returns true if all components of `a` and `b` are within `localEpsilon` of each other.
    bool fequals(Vec3 a, Vec3 b, float localEpsilon = epsilon) {
        return fequals(a.x, b.x, localEpsilon) && fequals(a.y, b.y, localEpsilon) && fequals(a.z, b.z, localEpsilon);
    }

    /// Returns true if all components of `a` and `b` are within `localEpsilon` of each other.
    bool fequals(Vec4 a, Vec4 b, float localEpsilon = epsilon) {
        return fequals(a.x, b.x, localEpsilon) && fequals(a.y, b.y, localEpsilon) && fequals(a.z, b.z, localEpsilon) && fequals(a.w, b.w, localEpsilon);
    }

    /// Converts degrees to radians.
    float toRadians(float degrees) {
        return degrees * pi180;
    }

    /// Converts degrees to radians.
    double toRadians64(double degrees) {
        return degrees * pi180;
    }

    /// Converts radians to degrees.
    float toDegrees(float radians) {
        return radians * dpi180;
    }

    /// Converts radians to degrees.
    double toDegrees64(double radians) {
        return radians * dpi180;
    }

    /// Converts a `Vec2` to an `IVec2` by truncating each component to an integer.
    IVec2 toIVec(Vec2 vec) {
        return IVec2(cast(int) vec.x, cast(int) vec.y);
    }

    /// Converts a `Vec3` to an `IVec3` by truncating each component to an integer.
    IVec3 toIVec(Vec3 vec) {
        return IVec3(cast(int) vec.x, cast(int) vec.y, cast(int) vec.z);
    }

    /// Converts a `Vec4` to an `IVec4` by truncating each component to an integer.
    IVec4 toIVec(Vec4 vec) {
        return IVec4(cast(int) vec.x, cast(int) vec.y, cast(int) vec.z, cast(int) vec.w);
    }

    /// Converts an `IVec2` to a `Vec2`.
    Vec2 toVec(IVec2 vec) {
        return Vec2(vec.x, vec.y);
    }

    /// Converts a `GVec2!short` to a `Vec2`.
    Vec2 toVec(GVec2!short vec) {
        return Vec2(vec.x, vec.y);
    }

    /// Converts an `IVec3` to a `Vec3`.
    Vec3 toVec(IVec3 vec) {
        return Vec3(vec.x, vec.y, vec.z);
    }

    /// Converts an `IVec4` to a `Vec4`.
    Vec4 toVec(IVec4 vec) {
        return Vec4(vec.x, vec.y, vec.z, vec.w);
    }

    /// Converts an `Rgba` color to a `Vec4` with components in the order `(r, g, b, a)`.
    Vec4 toVec(Rgba color) {
        return Vec4(color.r, color.g, color.b, color.a);
    }

    /// Converts a `Rect` to an `IRect` by truncating position and size components to integers.
    IRect toIRect(Rect rect) {
        return IRect(rect.position.toIVec(), rect.size.toIVec());
    }

    /// Converts an `IRect` to a `Rect`.
    Rect toRect(IRect rect) {
        return Rect(rect.position.toVec(), rect.size.toVec());
    }

    /// Converts an `SRect` to a `Rect`.
    Rect toRect(SRect rect) {
        return Rect(rect.position.toVec(), rect.size.toVec());
    }

    /// Converts a packed 24-bit RGB integer to an `Rgba` color with full opacity.
    Rgba toRgb(uint rgb) {
        return Rgba(
            (rgb & 0xFF0000) >> 16,
            (rgb & 0xFF00) >> 8,
            (rgb & 0xFF),
        );
    }

    /// Converts a packed 32-bit RGBA integer to an `Rgba` color.
    Rgba toRgba(uint rgba) {
        return Rgba(
            (rgba & 0xFF000000) >> 24,
            (rgba & 0xFF0000) >> 16,
            (rgba & 0xFF00) >> 8,
            (rgba & 0xFF),
        );
    }
}

@trusted {
    /// Converts a `Vec3` to an `Rgba` color, clamping each component to the range [0, 255] with full opacity.
    Rgba toRgba(Vec3 vec) {
        return Rgba(
            cast(ubyte) clamp(vec.x, 0.0f, 255.0f),
            cast(ubyte) clamp(vec.y, 0.0f, 255.0f),
            cast(ubyte) clamp(vec.z, 0.0f, 255.0f),
            255,
        );
    }

    /// Converts a `Vec4` to an `Rgba` color, clamping each component to the range [0, 255].
    Rgba toRgba(Vec4 vec) {
        return Rgba(
            cast(ubyte) clamp(vec.x, 0.0f, 255.0f),
            cast(ubyte) clamp(vec.y, 0.0f, 255.0f),
            cast(ubyte) clamp(vec.z, 0.0f, 255.0f),
            cast(ubyte) clamp(vec.w, 0.0f, 255.0f),
        );
    }

    /// Converts a hex color string (e.g. `"#RGB"`, `"RRGGBB"`, `"RRGGBBAA"`) to an `Rgba` color.
    /// Returns `Rgba()` if the string is invalid.
    Rgba toRgba(IStr str) {
        auto startsWithSymbol = str.length == 0 ? false : str[0] == '#';
        auto isRgb = str.length == 6 + startsWithSymbol;
        auto isRgba = str.length == 8 + startsWithSymbol;
        if (!isRgb && !isRgba) return Rgba();
        uint hex = 0;
        foreach (c; str[startsWithSymbol .. $]) {
            uint digit = 0;
            if (c >= '0' && c <= '9') {
                digit = cast(uint) (c - '0');
            } else if (c >= 'a' && c <= 'f') {
                digit = cast(uint) (10 + (c - 'a'));
            } else if (c >= 'A' && c <= 'F') {
                digit = cast(uint) (10 + (c - 'A'));
            } else {
                return Rgba();
            }
            hex = (hex << 4) | digit;
        }
        if (isRgb) return hex.toRgb();
        return hex.toRgba();
    }

    /// Returns the linear interpolation between `from` and `to` by `weight`, applied per component.
    Vec2 lerp(Vec2 from, Vec2 to, float weight) {
        return Vec2(
            lerp(from.x, to.x, weight),
            lerp(from.y, to.y, weight),
        );
    }

    /// Returns the linear interpolation between `from` and `to` by `weight`, applied per component.
    Vec3 lerp(Vec3 from, Vec3 to, float weight) {
        return Vec3(
            lerp(from.x, to.x, weight),
            lerp(from.y, to.y, weight),
            lerp(from.z, to.z, weight),
        );
    }

    /// Returns the linear interpolation between `from` and `to` by `weight`, applied per component.
    Vec4 lerp(Vec4 from, Vec4 to, float weight) {
        return Vec4(
            lerp(from.x, to.x, weight),
            lerp(from.y, to.y, weight),
            lerp(from.z, to.z, weight),
            lerp(from.w, to.w, weight),
        );
    }

    /// Returns the rounding function corresponding to the given `Rounding` type.
    RoundingFunc rounding(Rounding type) {
        final switch (type) {
            case Rounding.none: return &roundNothing;
            case Rounding.floor: return &floor;
            case Rounding.round: return &round;
            case Rounding.ceil: return &ceil;
        }
    }

    /// Returns the 64-bit rounding function corresponding to the given `Rounding` type.
    Rounding64Func rounding64(Rounding type) {
        final switch (type) {
            case Rounding.none: return &roundNothing64;
            case Rounding.floor: return &floor64;
            case Rounding.round: return &round64;
            case Rounding.ceil: return &ceil64;
        }
    }

    /// Returns the easing function corresponding to the given `Easing` type.
    EasingFunc easing(Easing type) {
        final switch (type) {
            case Easing.linear: return &easeLinear;
            case Easing.inSine: return &easeInSine;
            case Easing.outSine: return &easeOutSine;
            case Easing.inOutSine: return &easeInOutSine;
            case Easing.inCubic: return &easeInCubic;
            case Easing.outCubic: return &easeOutCubic;
            case Easing.inOutCubic: return &easeInOutCubic;
            case Easing.inQuint: return &easeInQuint;
            case Easing.outQuint: return &easeOutQuint;
            case Easing.inOutQuint: return &easeInOutQuint;
            case Easing.inCirc: return &easeInCirc;
            case Easing.outCirc: return &easeOutCirc;
            case Easing.inOutCirc: return &easeInOutCirc;
            case Easing.inElastic: return &easeInElastic;
            case Easing.outElastic: return &easeOutElastic;
            case Easing.inOutElastic: return &easeInOutElastic;
            case Easing.inQuad: return &easeInQuad;
            case Easing.outQuad: return &easeOutQuad;
            case Easing.inOutQuad: return &easeInOutQuad;
            case Easing.inQuart: return &easeInQuart;
            case Easing.outQuart: return &easeOutQuart;
            case Easing.inOutQuart: return &easeInOutQuart;
            case Easing.inExpo: return &easeInExpo;
            case Easing.outExpo: return &easeOutExpo;
            case Easing.inOutExpo: return &easeInOutExpo;
            case Easing.inBack: return &easeInBack;
            case Easing.outBack: return &easeOutBack;
            case Easing.inOutBack: return &easeInOutBack;
            case Easing.inBounce: return &easeInBounce;
            case Easing.outBounce: return &easeOutBounce;
            case Easing.inOutBounce: return &easeInOutBounce;
        }
    }

    /// Moves `from` toward 1 by `delta` if `to` is true, or toward 0 if false. Result is clamped to [0, 1].
    float moveToState(float from, bool to, float delta) {
        return to ? min(1.0f, from + delta) : max(0.0f, from - delta);
    }

    /// Moves `from` toward 1 by `delta` if `to` is true, or toward 0 if false. Result is clamped to [0, 1].
    double moveToState64(double from, bool to, double delta) {
        return to ? min(1.0, from + delta) : max(0.0, from - delta);
    }

    /// Moves `weight` by ref toward the `target` state by `speed` and returns the updated value.
    float followState(ref float weight, bool target, float speed) {
        weight = weight.moveToState(target, speed);
        return weight;
    }

    /// Moves `weight` by ref toward the `target` state by `speed` and returns the updated value.
    double followState64(ref double weight, bool target, double speed) {
        weight = weight.moveToState64(target, speed);
        return weight;
    }

    /// Moves `from` toward `to` by at most `delta`, stopping exactly at `to`.
    float moveTo(float from, float to, float delta) {
        return (abs(to - from) > abs(delta))
            ? from + sign(to - from) * delta
            : to;
    }

    /// Moves `from` toward `to` by at most `delta`, stopping exactly at `to`.
    double moveTo64(double from, double to, double delta) {
        return (abs(to - from) > abs(delta))
            ? from + sign(to - from) * delta
            : to;
    }

    /// Moves `from` toward `to` per component by at most `delta`, stopping exactly at `to`.
    Vec2 moveTo(Vec2 from, Vec2 to, Vec2 delta) {
        Vec2 result = void;
        auto offset = from.directionTo(to) * delta;
        if (abs(to.x - from.x) > abs(offset.x)) result.x = from.x + offset.x;
        else result.x = to.x;
        if (abs(to.y - from.y) > abs(offset.y)) result.y = from.y + offset.y;
        else result.y = to.y;
        return result;
    }

    /// Moves `from` toward `to` per component by at most `delta`, stopping exactly at `to`.
    Vec3 moveTo(Vec3 from, Vec3 to, Vec3 delta) {
        Vec3 result = void;
        auto offset = from.directionTo(to) * delta;
        if (abs(to.x - from.x) > abs(offset.x)) result.x = from.x + offset.x;
        else result.x = to.x;
        if (abs(to.y - from.y) > abs(offset.y)) result.y = from.y + offset.y;
        else result.y = to.y;
        if (abs(to.z - from.z) > abs(offset.z)) result.z = from.z + offset.z;
        else result.z = to.z;
        return result;
    }

    /// Moves `from` toward `to` per component by at most `delta`, stopping exactly at `to`.
    Vec4 moveTo(Vec4 from, Vec4 to, Vec4 delta) {
        Vec4 result = void;
        auto offset = from.directionTo(to) * delta;
        if (abs(to.x - from.x) > abs(offset.x)) result.x = from.x + offset.x;
        else result.x = to.x;
        if (abs(to.y - from.y) > abs(offset.y)) result.y = from.y + offset.y;
        else result.y = to.y;
        if (abs(to.z - from.z) > abs(offset.z)) result.z = from.z + offset.z;
        else result.z = to.z;
        if (abs(to.w - from.w) > abs(offset.w)) result.w = from.w + offset.w;
        else result.w = to.w;
        return result;
    }

    /// Moves `from` toward `to` by `delta` each step, decelerating as it approaches using `slowdown`.
    /// A `slowdown` value around 0.1 gives a natural deceleration feel.
    float moveToWithSlowdown(float from, float to, float delta, float slowdown) {
        if (from.fequals(to)) return to;
        auto target = ((from * (slowdown - 1.0f)) + to) / slowdown;
        return from + (target - from) * delta;
    }

    /// Moves `from` toward `to` by `delta` each step, decelerating as it approaches using `slowdown`.
    /// A `slowdown` value around 0.1 gives a natural deceleration feel.
    double moveToWithSlowdown64(double from, double to, double delta, double slowdown) {
        if (from.fequals64(to)) return to;
        auto target = ((from * (slowdown - 1.0)) + to) / slowdown;
        return from + (target - from) * delta;
    }

    /// Moves `from` toward `to` per component by `delta`, decelerating as it approaches using `slowdown`.
    /// A `slowdown` value around 0.1 gives a natural deceleration feel.
    Vec2 moveToWithSlowdown(Vec2 from, Vec2 to, Vec2 delta, float slowdown) {
        return Vec2(
            moveToWithSlowdown(from.x, to.x, delta.x, slowdown),
            moveToWithSlowdown(from.y, to.y, delta.y, slowdown),
        );
    }

    /// Moves `from` toward `to` per component by `delta`, decelerating as it approaches using `slowdown`.
    /// A `slowdown` value around 0.1 gives a natural deceleration feel.
    Vec3 moveToWithSlowdown(Vec3 from, Vec3 to, Vec3 delta, float slowdown) {
        return Vec3(
            moveToWithSlowdown(from.x, to.x, delta.x, slowdown),
            moveToWithSlowdown(from.y, to.y, delta.y, slowdown),
            moveToWithSlowdown(from.z, to.z, delta.z, slowdown),
        );
    }

    /// Moves `from` toward `to` per component by `delta`, decelerating as it approaches using `slowdown`.
    /// A `slowdown` value around 0.1 gives a natural deceleration feel.
    Vec4 moveToWithSlowdown(Vec4 from, Vec4 to, Vec4 delta, float slowdown) {
        return Vec4(
            moveToWithSlowdown(from.x, to.x, delta.x, slowdown),
            moveToWithSlowdown(from.y, to.y, delta.y, slowdown),
            moveToWithSlowdown(from.z, to.z, delta.z, slowdown),
            moveToWithSlowdown(from.w, to.w, delta.w, slowdown),
        );
    }
}

// Function test.
unittest {
    assert(sign(-69) == -1);
    assert(sign(0) == 0);
    assert(sign(420) == 1);
    assert(sign(float.nan) == 0);

    assert(min3(6, 9, 4) == 4);
    assert(max3(6, 9, 4) == 9);
    assert(min4(6, 9, 4, 20) == 4);
    assert(max4(6, 9, 4, 20) == 20);

    assert(clamp(1, 6, 9) == 6);
    assert(clamp(6, 6, 9) == 6);
    assert(clamp(8, 6, 9) == 8);
    assert(clamp(9, 6, 9) == 9);
    assert(clamp(11, 6, 9) == 9);

    assert(wrap!uint(0, 0, 69) == 0);
    assert(wrap!uint(1, 0, 69) == 1);
    assert(wrap!uint(68, 0, 69) == 68);
    assert(wrap!uint(69, 0, 69) == 0);

    assert(wrap!uint(9, 9, 69) == 9);
    assert(wrap!uint(10, 9, 69) == 10);
    assert(wrap!uint(68, 9, 69) == 68);
    assert(wrap!uint(69, 9, 69) == 9);
    assert(wrap!uint(8, 9, 69) == 68);

    assert(cast(int) round(wrap!float(0, 0, 69)) == 0);
    assert(cast(int) round(wrap!float(1, 0, 69)) == 1);
    assert(cast(int) round(wrap!float(68, 0, 69)) == 68);
    assert(cast(int) round(wrap!float(69, 0, 69)) == 0);

    assert(cast(int) round(wrap!float(9, 9, 69)) == 9);
    assert(cast(int) round(wrap!float(10, 9, 69)) == 10);
    assert(cast(int) round(wrap!float(68, 9, 69)) == 68);
    assert(cast(int) round(wrap!float(69, 9, 69)) == 9);
    assert(cast(int) round(wrap!float(8, 9, 69)) == 68);

    assert(wrap!int(0, 0, 69) == 0);
    assert(wrap!int(1, 0, 69) == 1);
    assert(wrap!int(68, 0, 69) == 68);
    assert(wrap!int(69, 0, 69) == 0);

    assert(wrap!int(9, 9, 69) == 9);
    assert(wrap!int(10, 9, 69) == 10);
    assert(wrap!int(68, 9, 69) == 68);
    assert(wrap!int(69, 9, 69) == 9);
    assert(wrap!int(8, 9, 69) == 68);

    assert(snap!int(0, 32) == 0);
    assert(snap!int(-1, 32) == 0);
    assert(snap!int(1, 32) == 0);
    assert(snap!int(-31, 32) == -32);
    assert(snap!int(-32, 32) == -32);
    assert(snap!int(31, 32) == 32);
    assert(snap!int(32, 32) == 32);

    assert(cast(int) round(snap!float(0, 32)) == 0);
    assert(cast(int) round(snap!float(-1, 32)) == 0);
    assert(cast(int) round(snap!float(1, 32)) == 0);
    assert(cast(int) round(snap!float(-31, 32)) == -32);
    assert(cast(int) round(snap!float(-32, 32)) == -32);
    assert(cast(int) round(snap!float(31, 32)) == 32);
    assert(cast(int) round(snap!float(32, 32)) == 32);

    assert(toRgb(0xff0000) == Rgba(255, 0, 0));
    assert(toRgb(0x00ff00) == Rgba(0, 255, 0));
    assert(toRgb(0x0000ff) == Rgba(0, 0, 255));
    assert(toRgba(0xff0000ff) == Rgba(255, 0, 0));
    assert(toRgba(0x00ff00ff) == Rgba(0, 255, 0));
    assert(toRgba(0x0000ffff) == Rgba(0, 0, 255));
}

// Vec test.
unittest {
    alias V2 = IVec2;
    auto v2 = V2(0, 1);
    v2 = -(-v2);
    v2 += V2(1);   v2 += 1;
    v2 = v2 + V2(1);
    v2 = v2 + 1;
    v2 = 1 + v2;
    v2 += V2(1);   v2 += 1;
    assert(v2 == V2(7, 8) && !v2.isZero);

    alias V3 = IVec3;
    auto v3 = V3(0, 1, 2);
    v3 = -(-v3);
    v3 += V3(1);   v3 += 1;
    v3 = v3 + V3(1);
    v3 = v3 + 1;
    v3 = 1 + v3;
    v3 += V3(1);   v3 += 1;
    assert(v3 == V3(7, 8, 9) && !v3.isZero);

    alias V4 = IVec4;
    auto v4 = V4(0, 1, 2, 3);
    v4 = -(-v4);
    v4 += V4(1);   v4 += 1;
    v4 = v4 + V4(1);
    v4 = v4 + 1;
    v4 = 1 + v4;
    v4 += V4(1);   v4 += 1;
    assert(v4 == V4(7, 8, 9, 10) && !v4.isZero);
}

// Regression test for rect growing, wrapping and tweens.
unittest {
    auto rect = IRect(10, 20, 30, 40);
    auto right = rect.addRight(5);
    assert(right == IRect(40, 20, 5, 40));
    assert(rect == IRect(10, 20, 35, 40));
    auto bottom = rect.addBottom(6);
    assert(bottom == IRect(10, 60, 35, 6));
    assert(rect == IRect(10, 20, 35, 46));

    assert(wrap(5, 3, 3) == 3);
    assert(wrap(5.0f, 3.0f, 3.0f) == 3.0f);
    assert(wrap(7, 0, 5) == 2);

    auto tween = Tween(0.0f, 10.0f, 1.0f, TweenMode.yoyo);
    tween.update(1.5f);
    assert(tween.isYoyoing);
    tween.reset();
    assert(!tween.isYoyoing && tween.time == 0.0f);
    auto looping = Tween(0.0f, 10.0f, 0.0f, TweenMode.loop);
    looping.update(0.5f);
    assert(looping.time == looping.time); // Not NaN.

    assert(moveTo64(0.0, 1.0e-10, 1.0) == 1.0e-10);
}

// Functions from the math.h header.
// I copy-pasted them from wasip1libc-d.
version (JokaMathStubs) {
    // The 64-bit versions use polynomials and double-double tricks, and the float versions reuse them with fewer terms.
    private @trusted {
    private bool _stdcSignBit(double x) {
        return ((*cast(ulong*) &x) >> 63) != 0;
    }

    private bool _stdcIsInf(double x) {
        return x == double.infinity || x == -double.infinity;
    }

    float _stdcFabsf(float x) {
        uint bits = (*cast(uint*) &x) & 0x7FFF_FFFFU;
        return *cast(float*) &bits;
    }

    double _stdcFabs(double x) {
        ulong bits = (*cast(ulong*) &x) & 0x7FFF_FFFF_FFFF_FFFFUL;
        return *cast(double*) &bits;
    }

    // Splits x into n * (pi / 2) + r, with |r| <= pi / 4, and returns r. The quadrant (n mod 4) goes into q.
    // Accurate for |x| up to about 1e9. Bigger values give imprecise (but valid) results.
    private double _stdcMathTrigSplit(double x, int* q) {
        enum pio2A = 1.57079632673412561417e+00; // pi / 2 split in three, so x - n * (pi / 2) stays exact.
        enum pio2B = 6.07710050630396597660e-11;
        enum pio2C = 2.02226624879595063154e-21;
        if (_stdcFabs(x) > 0x1p30) x = stdc_remainder(x, (pi * 2.0));
        auto n = basicFloor64(x * dpi2 + 0.5);
        *q = cast(int) n & 3;
        return ((x - n * pio2A) - n * pio2B) - n * pio2C;
    }

    // stdc_sin(r) and stdc_cos(r) for |r| <= pi / 4, double precision.
    private double _stdcMathSinPoly(double r) {
        auto z = r * r;
        return r + r * z * (-0.16666666666666666 + z * (0.008333333333330948 + z * (-0.00019841269836758574
            + z * (2.755731610255244e-06 + z * (-2.5051131845003624e-08 + z * 1.5918129294866608e-10)))));
    }

    private double _stdcMathCosPoly(double r) {
        auto z = r * r;
        return 1.0 - 0.5 * z + z * z * (0.041666666666666664 + z * (-0.0013888888888887398 + z * (2.480158729876569e-05
            + z * (-2.7557317271729793e-07 + z * (2.08761462684032e-09 + z * -1.1382632425521717e-11)))));
    }

    // stdc_sin(r) and stdc_cos(r) for |r| <= pi / 4, float precision.
    private double _stdcMathSinPolyF(double r) {
        auto z = r * r;
        return r + r * z * (-0.1666666466231438 + z * (0.008332748270629749 + z * -0.00019587890880412386));
    }

    private double _stdcMathCosPolyF(double r) {
        auto z = r * r;
        return 1.0 - 0.5 * z + z * z * (0.04166666465950221 + z * (-0.0013888303035894866 + z * 2.4547942085071572e-05));
    }

    double stdc_sin(double x) {
        if (x != x || _stdcIsInf(x)) return double.nan;
        if (_stdcFabs(x) < 0x1p-26) return x; // stdc_sin(x) == x here. Also keeps -0.
        int q = void;
        auto r = _stdcMathTrigSplit(x, &q);
        switch (q) {
            case 0:  return _stdcMathSinPoly(r);
            case 1:  return _stdcMathCosPoly(r);
            case 2:  return -_stdcMathSinPoly(r);
            default: return -_stdcMathCosPoly(r);
        }
    }

    float stdc_sinf(float x) {
        if (x != x || _stdcIsInf(x)) return float.nan;
        if (_stdcFabsf(x) < 0x1p-12f) return x;
        int q = void;
        auto r = _stdcMathTrigSplit(x, &q);
        switch (q) {
            case 0:  return cast(float) _stdcMathSinPolyF(r);
            case 1:  return cast(float) _stdcMathCosPolyF(r);
            case 2:  return cast(float) -_stdcMathSinPolyF(r);
            default: return cast(float) -_stdcMathCosPolyF(r);
        }
    }

    double stdc_cos(double x) {
        if (x != x || _stdcIsInf(x)) return double.nan;
        int q = void;
        auto r = _stdcMathTrigSplit(x, &q);
        switch (q) {
            case 0:  return _stdcMathCosPoly(r);
            case 1:  return -_stdcMathSinPoly(r);
            case 2:  return -_stdcMathCosPoly(r);
            default: return _stdcMathSinPoly(r);
        }
    }

    float stdc_cosf(float x) {
        if (x != x || _stdcIsInf(x)) return float.nan;
        int q = void;
        auto r = _stdcMathTrigSplit(x, &q);
        switch (q) {
            case 0:  return cast(float) _stdcMathCosPolyF(r);
            case 1:  return cast(float) -_stdcMathSinPolyF(r);
            case 2:  return cast(float) -_stdcMathCosPolyF(r);
            default: return cast(float) _stdcMathSinPolyF(r);
        }
    }

    double stdc_tan(double x) {
        if (x != x || _stdcIsInf(x)) return double.nan;
        if (_stdcFabs(x) < 0x1p-26) return x;
        int q = void;
        auto r = _stdcMathTrigSplit(x, &q);
        auto s = _stdcMathSinPoly(r);
        auto c = _stdcMathCosPoly(r);
        return (q & 1) ? -c / s : s / c;
    }

    float stdc_tanf(float x) {
        if (x != x || _stdcIsInf(x)) return float.nan;
        if (_stdcFabsf(x) < 0x1p-12f) return x;
        int q = void;
        auto r = _stdcMathTrigSplit(x, &q);
        auto s = _stdcMathSinPolyF(r);
        auto c = _stdcMathCosPolyF(r);
        return cast(float) ((q & 1) ? -c / s : s / c);
    }

    // Returns x * 2^n.
    private double _stdcMathScale(double x, int n) {
        while (n > 1023)  { x *= 0x1p1023;  n -= 1023; }
        while (n < -1022) { x *= 0x1p-1022; n += 1022; }
        ulong bits = cast(ulong) (n + 1023) << 52;
        return x * *cast(double*) &bits;
    }

    // Splits x (positive, finite) into m * 2^e with m in [stdc_sqrt(0.5), stdc_sqrt(2)].
    // Returns s = (m - 1) / (m + 1), where ln(m) = 2 * (s + s^3/3 + s^5/5 + ...) and |s| <= 0.172.
    private double _stdcMathLogSplit(double x, int* e) {
        *e = 0;
        if (x < 0x1p-1022) { x *= 0x1p54; *e = -54; } // Subnormals.
        ulong bits = *cast(ulong*) &x;
        *e += cast(int) ((bits >> 52) & 0x7FF) - 1023;
        bits = (bits & 0xF_FFFF_FFFF_FFFF) | (1023UL << 52);
        auto m = *cast(double*) &bits;
        if (m > sqrt2) { m *= 0.5; *e += 1; }
        return (m - 1.0) / (m + 1.0);
    }

    // ln(m) from s, double precision.
    private double _stdcMathLogPoly(double s) {
        auto s2 = s * s;
        auto p = s2 * (1.0 / 3 + s2 * (1.0 / 5 + s2 * (1.0 / 7 + s2 * (1.0 / 9 + s2 * (1.0 / 11
            + s2 * (1.0 / 13 + s2 * (1.0 / 15 + s2 * (1.0 / 17 + s2 * (1.0 / 19 + s2 * (1.0 / 21))))))))));
        return 2.0 * (s + s * p);
    }

    // ln(m) from s, float precision.
    private double _stdcMathLogPolyF(double s) {
        auto s2 = s * s;
        auto p = s2 * (1.0 / 3 + s2 * (1.0 / 5 + s2 * (1.0 / 7 + s2 * (1.0 / 9 + s2 * (1.0 / 11)))));
        return 2.0 * (s + s * p);
    }

    // e^r for |r| <= ln(2) / 2, double precision.
    private double _stdcMathExpPoly(double r) {
        return 1.0 + r * (1.0 + r * (1.0 / 2 + r * (1.0 / 6 + r * (1.0 / 24 + r * (1.0 / 120
            + r * (1.0 / 720 + r * (1.0 / 5040 + r * (1.0 / 40320 + r * (1.0 / 362880
            + r * (1.0 / 3628800 + r * (1.0 / 39916800 + r * (1.0 / 479001600 + r * (1.0 / 6227020800)))))))))))));
    }

    // e^r for |r| <= ln(2) / 2, float precision.
    private double _stdcMathExpPolyF(double r) {
        return 1.0 + r * (1.0 + r * (1.0 / 2 + r * (1.0 / 6 + r * (1.0 / 24 + r * (1.0 / 120
            + r * (1.0 / 720 + r * (1.0 / 5040)))))));
    }

    // Splits x into n * ln(2) + r, with |r| <= ln(2) / 2. Assumes x is in exp range.
    private double _stdcMathExpSplit(double x, int* n) {
        enum ln2Hi = 6.93147180369123816490e-01; // ln(2) split in two, so x - n * ln(2) stays exact.
        enum ln2Lo = 1.90821492927058770002e-10;
        *n = cast(int) (x * log2e + (x < 0 ? -0.5 : 0.5));
        return (x - *n * ln2Hi) - *n * ln2Lo;
    }

    // stdc_atan(k / 8) for k = 0 .. 8.
    private immutable double[9] _stdcMathAtanTable = [
        0.0, 0.12435499454676144, 0.24497866312686414, 0.35877067027057225, 0.4636476090008061,
        0.5585993153435624, 0.6435011087932844, 0.7188299996216245, 0.7853981633974483,
    ];

    // stdc_atan(x) for x in [0, 1]. Uses stdc_atan(x) = stdc_atan(c) + stdc_atan((x - c) / (1 + x * c)) with c = k / 8, so |t| <= 1/16.
    private double _stdcMathAtanKernel(double x, bool isFloat) {
        auto k = cast(int) (x * 8.0 + 0.5);
        auto c = k * 0.125;
        auto t = (x - c) / (1.0 + x * c);
        auto t2 = t * t;
        double p = void;
        if (isFloat) {
            p = t2 * (1.0 / 3 - t2 * (1.0 / 5 - t2 * (1.0 / 7)));
        } else {
            p = t2 * (1.0 / 3 - t2 * (1.0 / 5 - t2 * (1.0 / 7 - t2 * (1.0 / 9 - t2 * (1.0 / 11
                - t2 * (1.0 / 13 - t2 * (1.0 / 15)))))));
        }
        return _stdcMathAtanTable[k] + (t - t * p);
    }

    double stdc_sqrt(double x) {
        if (x != x || x < 0) return double.nan;
        if (x == 0 || x == double.infinity) return x;
        if (x < 0x1p-1000) return stdc_sqrt(x * 0x1p600) * 0x1p-300;

        // Guess 1 / stdc_sqrt(x) with the bit trick, refine without division, then one Newton step for stdc_sqrt(x).
        ulong bits = 0x5FE6_EB50_C7B5_37A9UL - ((*cast(ulong*) &x) >> 1);
        auto y = *cast(double*) &bits;
        auto h = 0.5 * x;
        foreach (i; 0 .. 3) y = y * (1.5 - h * y * y);
        auto s = x * y;
        return 0.5 * (s + x / s);
    }

    float stdc_sqrtf(float x) {
        if (x != x || x < 0) return float.nan;
        if (x == 0 || x == float.infinity) return x;
        double dx = x;
        if (dx < 0x1p-1000) return cast(float) stdc_sqrt(dx); // Never for floats, but keeps the trick below valid.

        ulong bits = 0x5FE6_EB50_C7B5_37A9UL - ((*cast(ulong*) &dx) >> 1);
        auto y = *cast(double*) &bits;
        auto h = 0.5 * dx;
        foreach (i; 0 .. 2) y = y * (1.5 - h * y * y);
        auto s = dx * y;
        return cast(float) (0.5 * (s + dx / s));
    }

    double stdc_log(double x) {
        if (x != x || x < 0) return double.nan;
        if (x == 0) return -double.infinity;
        if (x == double.infinity) return x;
        int e = void;
        auto lnm = _stdcMathLogPoly(_stdcMathLogSplit(x, &e));
        return lnm + e * ln2;
    }

    float stdc_logf(float x) {
        if (x != x || x < 0) return float.nan;
        if (x == 0) return -float.infinity;
        if (x == float.infinity) return x;
        int e = void;
        auto lnm = _stdcMathLogPolyF(_stdcMathLogSplit(x, &e));
        return cast(float) (lnm + e * ln2);
    }

    double stdc_log2(double x) {
        if (x != x || x < 0) return double.nan;
        if (x == 0) return -double.infinity;
        if (x == double.infinity) return x;
        int e = void;
        auto lnm = _stdcMathLogPoly(_stdcMathLogSplit(x, &e));
        return lnm * log2e + e;
    }

    float stdc_log2f(float x) {
        if (x != x || x < 0) return float.nan;
        if (x == 0) return -float.infinity;
        if (x == float.infinity) return x;
        int e = void;
        auto lnm = _stdcMathLogPolyF(_stdcMathLogSplit(x, &e));
        return cast(float) (lnm * log2e + e);
    }

    double stdc_log10(double x) {
        enum log10Of2 = 0.30102999566398119521373889472449302;
        if (x != x || x < 0) return double.nan;
        if (x == 0) return -double.infinity;
        if (x == double.infinity) return x;
        int e = void;
        auto lnm = _stdcMathLogPoly(_stdcMathLogSplit(x, &e));
        return lnm * log10e + e * log10Of2;
    }

    float stdc_log10f(float x) {
        enum log10Of2 = 0.30102999566398119521373889472449302;
        if (x != x || x < 0) return float.nan;
        if (x == 0) return -float.infinity;
        if (x == float.infinity) return x;
        int e = void;
        auto lnm = _stdcMathLogPolyF(_stdcMathLogSplit(x, &e));
        return cast(float) (lnm * log10e + e * log10Of2);
    }

    double stdc_exp(double x) {
        if (x != x) return x;
        if (x > 709.782712893384) return double.infinity;
        if (x < -745.1332191019412) return 0.0;
        int n = void;
        auto r = _stdcMathExpSplit(x, &n);
        return _stdcMathScale(_stdcMathExpPoly(r), n);
    }

    float stdc_expf(float x) {
        if (x != x) return x;
        if (x > 88.72284f) return float.infinity;
        if (x < -103.97208f) return 0.0f;
        int n = void;
        auto r = _stdcMathExpSplit(x, &n);
        return cast(float) _stdcMathScale(_stdcMathExpPolyF(r), n);
    }

    double stdc_exp2(double x) {
        if (x != x) return x;
        if (x >= 1024.0) return double.infinity;
        if (x < -1075.0) return 0.0;
        auto n = cast(int) (x + (x < 0 ? -0.5 : 0.5));
        auto f = x - n; // Exact.
        return _stdcMathScale(_stdcMathExpPoly(f * ln2), n);
    }

    float stdc_exp2f(float x) {
        if (x != x) return x;
        if (x >= 128.0f) return float.infinity;
        if (x < -150.0f) return 0.0f;
        auto n = cast(int) (x + (x < 0 ? -0.5f : 0.5f));
        auto f = cast(double) x - n; // Exact.
        return cast(float) _stdcMathScale(_stdcMathExpPolyF(f * ln2), n);
    }

    // The exact rounding error of a * b, given product = a * b rounded (Dekker).
    // Needs |a| and |b| below 2^995, and the product far from underflow.
    private double _stdcMathMulError(double a, double b, double product) {
        enum splitter = 134217729.0; // 2^27 + 1.
        auto t = a * splitter;
        auto aHi = t - (t - a);
        auto aLo = a - aHi;
        t = b * splitter;
        auto bHi = t - (t - b);
        auto bLo = b - bHi;
        return ((aHi * bHi - product) + aHi * bLo + aLo * bHi) + aLo * bLo;
    }

    // Multiplies the double-double number (hi + lo) by (bHi + bLo), keeping about 100 bits.
    private void _stdcMathMulDouble(double* hi, double* lo, double bHi, double bLo) {
        auto product = *hi * bHi;
        auto error = _stdcMathMulError(*hi, bHi, product) + (*hi * bLo + *lo * bHi);
        auto sum = product + error;
        *lo = error - (sum - product);
        *hi = sum;
    }

    // stdc_log(x) as hi + lo with about 100 bits, for positive finite x. Used by pow.
    private double _stdcMathLogDouble(double x, double* lo) {
        enum ln2Hi = 6.93147180369123816490e-01; // ln(2) split in two, so e * ln2Hi is exact.
        enum ln2Lo = 1.90821492927058770002e-10;

        // x = m * 2^e with m in [stdc_sqrt(0.5), stdc_sqrt(2)].
        auto e = 0;
        if (x < 0x1p-1022) { x *= 0x1p54; e = -54; } // Subnormals.
        ulong bits = *cast(ulong*) &x;
        e += cast(int) ((bits >> 52) & 0x7FF) - 1023;
        bits = (bits & 0xF_FFFF_FFFF_FFFF) | (1023UL << 52);
        auto m = *cast(double*) &bits;
        if (m > sqrt2) { m *= 0.5; e += 1; }

        // s = f / (2 + f) with f = m - 1, as s + sLo. Then ln(m) = 2 * (s + s^3/3 + s^5/5 + ...).
        auto f = m - 1.0; // Exact.
        auto dHi = 2.0 + f;
        auto dLo = f - (dHi - 2.0); // 2 + f == dHi + dLo exactly.
        auto s = f / dHi;
        auto p = s * dHi;
        auto sLo = (((f - p) - _stdcMathMulError(s, dHi, p)) - s * dLo) / dHi;
        // The s^3/3 term is still big enough to matter, so it gets extra precision too.
        enum twoThirdsHi = 0.6666666666666666;
        enum twoThirdsLo = 3.700743415417188e-17;
        auto z = s * s;
        auto zError = _stdcMathMulError(s, s, z);
        auto cube = s * z;
        auto cubeError = _stdcMathMulError(s, z, cube) + s * zError;
        auto third = cube * twoThirdsHi; // 2s^3 / 3.
        auto thirdError = _stdcMathMulError(cube, twoThirdsHi, third) + (cubeError * twoThirdsHi + cube * twoThirdsLo);
        auto rest = 2.0 * s * z * z * (1.0 / 5 + z * (1.0 / 7 + z * (1.0 / 9 + z * (1.0 / 11 + z * (1.0 / 13
            + z * (1.0 / 15 + z * (1.0 / 17 + z * (1.0 / 19 + z * (1.0 / 21 + z * (1.0 / 23 + z * (1.0 / 25)))))))))));

        // e * ln2Hi + 2s + 2s^3/3 is added exactly (Knuth), everything small goes into the low part.
        auto a = e * ln2Hi;
        auto b = 2.0 * s;
        auto hi = a + b;
        auto v = hi - a;
        auto low = (a - (hi - v)) + (b - v);
        auto hi2 = hi + third;
        v = hi2 - hi;
        low += (hi - (hi2 - v)) + (third - v);
        low += thirdError + 2.0 * sLo * (1.0 + z) + rest + e * ln2Lo; // The (1 + z) is sLo's effect on the s^3 term.
        auto result = hi2 + low;
        *lo = low - (result - hi2);
        return result;
    }

    // x^n for integers, with double-double squaring so the error doesn't grow with n.
    // Returns false when the numbers could get too big or small for that, and pow falls back to exp and log.
    private bool _stdcMathPowInt(double x, long n, double* result) {
        int e = void;
        _stdcFrexp(x, &e);
        auto k = cast(ulong) (n < 0 ? -n : n);
        if (k * (cast(ulong) (e < 0 ? -e : e) + 1) > 900) return false;

        auto hi = 1.0;
        auto lo = 0.0;
        auto baseHi = x;
        auto baseLo = 0.0;
        while (true) {
            if (k & 1) _stdcMathMulDouble(&hi, &lo, baseHi, baseLo);
            k >>= 1;
            if (k == 0) break;
            auto copyHi = baseHi;
            auto copyLo = baseLo;
            _stdcMathMulDouble(&baseHi, &baseLo, copyHi, copyLo);
        }
        if (n < 0) {
            // 1 / (hi + lo), with one correction step.
            auto q = 1.0 / hi;
            auto p = q * hi;
            auto residual = ((1.0 - p) - _stdcMathMulError(q, hi, p)) - q * lo;
            *result = q + residual * q;
        } else {
            *result = hi + lo;
        }
        return true;
    }

    double stdc_pow(double x, double y) {
        if (y == 0 || x == 1) return 1.0;
        if (x != x || y != y) return double.nan;
        auto ax = _stdcFabs(x);
        if (_stdcIsInf(y)) {
            if (ax == 1) return 1.0;
            return (ax > 1) == (y > 0) ? double.infinity : 0.0;
        }

        auto isInt = _stdcFabs(y) < 0x1p53 && y == cast(double) cast(long) y;
        auto isOdd = isInt && (cast(long) y & 1);
        auto sign = (_stdcSignBit(x) && isOdd) ? -1.0 : 1.0;
        if (ax == 0) return sign * (y > 0 ? 0.0 : double.infinity);
        if (ax == double.infinity) return sign * (y > 0 ? double.infinity : 0.0);
        if (x < 0 && !isInt && _stdcFabs(y) < 0x1p53) return double.nan; // Beyond 2^53 every double is an even integer.

        if (isInt && _stdcFabs(y) < 0x1p31) {
            auto n = cast(long) y;
            if (n == 1) return x;
            if (n == -1) return 1.0 / x;
            if (n == 2) return x * x;
            if (n == 3) return x * x * x; // Small powers stay plain for speed, within 2 ulp.
            if (n == 4) { auto x2 = x * x; return x2 * x2; }
            if (n == -2) return 1.0 / (x * x);
            double result = void;
            if (_stdcMathPowInt(x, n, &result)) return result;
        }

        // x^y = e^(y * stdc_log(x)), with stdc_log(x) and the product kept in extra precision.
        double logLo = void;
        auto logHi = _stdcMathLogDouble(ax, &logLo);
        auto z = y * logHi;
        if (!(_stdcFabs(z) < 1000)) return sign * stdc_exp(z); // Overflow or underflow anyway.
        auto zLo = _stdcMathMulError(y, logHi, z) + y * logLo;
        auto r = stdc_exp(z);
        if (r == 0 || _stdcIsInf(r)) return sign * r; // Adding to infinity or zero would give NaN (inf * 0).
        return sign * (r + r * zLo);
    }

    float stdc_powf(float x, float y) {
        return cast(float) stdc_pow(x, y);
    }

    double stdc_fmod(double x, double y) {
        if (x != x || y != y || _stdcIsInf(x) || y == 0) return double.nan;
        auto ax = _stdcFabs(x);
        auto ay = _stdcFabs(y);
        if (ax < ay) return x;

        // Long division in binary. Every subtraction is exact.
        auto r = ax;
        auto d = ay;
        while (d <= r * 0.5) d *= 2.0;
        while (d >= ay) {
            if (r >= d) r -= d;
            d *= 0.5;
        }
        return x < 0 ? -r : r;
    }

    float stdc_fmodf(float x, float y) {
        return cast(float) stdc_fmod(x, y);
    }

    double stdc_remainder(double x, double y) {
        if (x != x || y != y || _stdcIsInf(x) || y == 0) return double.nan;
        auto ay = _stdcFabs(y);
        auto r = _stdcFabs(x);
        if (ay <= double.max * 0.5) r = stdc_fmod(r, 2.0 * ay); // Now r is in [0, 2 * ay).

        // Round to nearest, ties to even.
        if (r > 0.5 * ay) {
            r -= ay;
            if (r >= 0.5 * ay) r -= ay;
        }
        return _stdcSignBit(x) ? -r : r;
    }

    float stdc_remainderf(float x, float y) {
        return cast(float) stdc_remainder(x, y);
    }

    double stdc_atan(double x) {
        if (x != x || x == 0) return x;
        auto ax = _stdcFabs(x);
        auto r = ax > 1 ? pi2 - _stdcMathAtanKernel(1.0 / ax, false) : _stdcMathAtanKernel(ax, false);
        return x < 0 ? -r : r;
    }

    float stdc_atanf(float x) {
        if (x != x || x == 0) return x;
        double ax = _stdcFabs(x);
        auto r = ax > 1 ? pi2 - _stdcMathAtanKernel(1.0 / ax, true) : _stdcMathAtanKernel(ax, true);
        return cast(float) (x < 0 ? -r : r);
    }

    double stdc_atan2(double y, double x) {
        if (x != x || y != y) return double.nan;
        auto negY = _stdcSignBit(y);
        if (_stdcIsInf(x) && _stdcIsInf(y)) {
            auto r = x > 0 ? pi4 : 3.0 * pi4;
            return negY ? -r : r;
        }
        if (x == 0) {
            if (y == 0) {
                auto r = _stdcSignBit(x) ? pi : 0.0;
                return negY ? -r : r;
            }
            return negY ? -pi2 : pi2;
        }
        auto r = stdc_atan(y / x);
        if (x < 0) r += negY ? -pi : pi;
        return r;
    }

    float stdc_atan2f(float y, float x) {
        return cast(float) stdc_atan2(y, x);
    }

    // stdc_asin(x) for |x| <= 0.5.
    private double _stdcMathAsinPoly(double x) {
        auto z = x * x;
        return x + x * z * (0.1666666666666665 + z * (0.07500000000020764 + z * (0.044642857103423646
            + z * (0.03038194736709848 + z * (0.02237204763174451 + z * (0.017355259955786323
            + z * (0.013929652902326633 + z * (0.011875494382636922 + z * (0.0078029494773533175
            + z * (0.01603551434914882 + z * (-0.010749050339697808 + z * 0.028169218060881414)))))))))));
    }

    private double _stdcMathAsinPolyF(double x) {
        auto z = x * x;
        return x + x * z * (0.16666672414795305 + z * (0.07498855072600821 + z * (0.04500138006991017
            + z * (0.026554542206161328 + z * 0.038085023561092654))));
    }

    enum _stdcMathPio2Hi = 1.57079632679489655800e+00; // pi / 2 and pi split in two, for the subtractions below.
    enum _stdcMathPio2Lo = 6.12323399573676603587e-17;
    enum _stdcMathPiHi = 3.14159265358979311600e+00;
    enum _stdcMathPiLo = 1.22464679914735317720e-16;

    // Uses stdc_asin(x) = pi/2 - 2 * stdc_asin(stdc_sqrt((1 - x) / 2)) above 0.5, so the polynomial only sees [0, 0.5].
    double stdc_asin(double x) {
        if (x != x || x > 1 || x < -1) return double.nan;
        auto ax = _stdcFabs(x);
        if (ax <= 0.5) return _stdcMathAsinPoly(x);
        auto s = stdc_sqrt((1.0 - ax) * 0.5);
        auto r = _stdcMathPio2Hi - (2.0 * _stdcMathAsinPoly(s) - _stdcMathPio2Lo);
        return x < 0 ? -r : r;
    }

    float stdc_asinf(float x) {
        if (x != x || x > 1 || x < -1) return float.nan;
        double ax = _stdcFabs(x);
        if (ax <= 0.5) return cast(float) _stdcMathAsinPolyF(x);
        auto s = stdc_sqrt((1.0 - ax) * 0.5);
        auto r = pi2 - 2.0 * _stdcMathAsinPolyF(s);
        return cast(float) (x < 0 ? -r : r);
    }

    double stdc_acos(double x) {
        if (x != x || x > 1 || x < -1) return double.nan;
        if (_stdcFabs(x) <= 0.5) return _stdcMathPio2Hi - (_stdcMathAsinPoly(x) - _stdcMathPio2Lo);
        if (x > 0) return 2.0 * _stdcMathAsinPoly(stdc_sqrt((1.0 - x) * 0.5));
        return _stdcMathPiHi - (2.0 * _stdcMathAsinPoly(stdc_sqrt((1.0 + x) * 0.5)) - _stdcMathPiLo);
    }

    float stdc_acosf(float x) {
        if (x != x || x > 1 || x < -1) return float.nan;
        double dx = x;
        if (_stdcFabs(dx) <= 0.5) return cast(float) (pi2 - _stdcMathAsinPolyF(dx));
        if (dx > 0) return cast(float) (2.0 * _stdcMathAsinPolyF(stdc_sqrt((1.0 - dx) * 0.5)));
        return cast(float) (pi - 2.0 * _stdcMathAsinPolyF(stdc_sqrt((1.0 + dx) * 0.5)));
    }

    // Splits x into m * 2^exp, with |m| in [0.5, 1).
    double _stdcFrexp(double x, int* exp) {
        if (x == 0 || x != x || _stdcIsInf(x)) {
            *exp = 0;
            return x;
        }
        auto e = 0;
        if (_stdcFabs(x) < 0x1p-1022) { x *= 0x1p54; e = -54; } // Subnormals.
        ulong bits = *cast(ulong*) &x;
        e += cast(int) ((bits >> 52) & 0x7FF) - 1022;
        bits = (bits & 0x800F_FFFF_FFFF_FFFFUL) | (1022UL << 52);
        *exp = e;
        return *cast(double*) &bits;
    }


        float stdc_ceilf(float x)  => basicCeil(x);
        double stdc_ceil(double x) => basicCeil64(x);
        float stdc_floorf(float x) => basicFloor(x);
        double stdc_floor(double x) => basicFloor64(x);
        float stdc_roundf(float x)  => basicRound(x);
        double stdc_round(double x) => basicRound64(x);
    }
} else {
    private @trusted pragma(inline, true) {
        extern(C) pragma(mangle, "asinf") float stdc_asinf(float x);
        extern(C) pragma(mangle, "asin") double stdc_asin(double x);
        extern(C) pragma(mangle, "acosf") float stdc_acosf(float x);
        extern(C) pragma(mangle, "acos") double stdc_acos(double x);
        extern(C) pragma(mangle, "atanf") float stdc_atanf(float x);
        extern(C) pragma(mangle, "atan") double stdc_atan(double x);
        extern(C) pragma(mangle, "atan2f") float stdc_atan2f(float y, float x);
        extern(C) pragma(mangle, "atan2") double stdc_atan2(double y, double x);
        extern(C) pragma(mangle, "tanf") float stdc_tanf(float x);
        extern(C) pragma(mangle, "tan")  double stdc_tan(double x);
        extern(C) pragma(mangle, "remainderf") float stdc_remainderf(float x, float y);
        extern(C) pragma(mangle, "remainder")  double stdc_remainder(double x, double y);
        extern(C) pragma(mangle, "fmodf") float stdc_fmodf(float x, float y);
        extern(C) pragma(mangle, "fmod")  double stdc_fmod(double x, double y);
        extern(C) pragma(mangle, "expf") float stdc_expf(float x);
        extern(C) pragma(mangle, "exp")  double stdc_exp(double x);
        extern(C) pragma(mangle, "exp2f") float stdc_exp2f(float x);
        extern(C) pragma(mangle, "exp2")  double stdc_exp2(double x);
        extern(C) pragma(mangle, "logf") float stdc_logf(float x);
        extern(C) pragma(mangle, "log")  double stdc_log(double x);
        extern(C) pragma(mangle, "log10f") float stdc_log10f(float x);
        extern(C) pragma(mangle, "log10")  double stdc_log10(double x);
        extern(C) pragma(mangle, "log2f") float stdc_log2f(float x);
        extern(C) pragma(mangle, "log2")  double stdc_log2(double x);
        extern(C) pragma(mangle, "powf") float stdc_powf(float base, float exp);
        extern(C) pragma(mangle, "pow")  double stdc_pow(double base, double exp);
        extern(C) pragma(mangle, "sqrtf") float stdc_sqrtf(float x);
        extern(C) pragma(mangle, "sqrt")  double stdc_sqrt(double x);
        extern(C) pragma(mangle, "sinf") float stdc_sinf(float x);
        extern(C) pragma(mangle, "sin")  double stdc_sin(double x);
        extern(C) pragma(mangle, "cosf") float stdc_cosf(float x);
        extern(C) pragma(mangle, "cos")  double stdc_cos(double x);
        extern(C) pragma(mangle, "ceilf") float stdc_ceilf(float x);
        extern(C) pragma(mangle, "ceil")  double stdc_ceil(double x);
        extern(C) pragma(mangle, "floorf") float stdc_floorf(float x);
        extern(C) pragma(mangle, "floor")  double stdc_floor(double x);
        extern(C) pragma(mangle, "roundf") float stdc_roundf(float x);
        extern(C) pragma(mangle, "round")  double stdc_round(double x);
    }
}
