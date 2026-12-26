# D Style Guide

The **official** Kapendev style guide for D.
Use it as a reference, not as a hard rule.

## Comments

- Prefer `//` over `/* */`. `/* */` is fine for copied code.
- Write comments like normal English: start with a capital letter and end with a `.`.
- Prefer `///` for documentation comments.
- Comments go above attributes and functions.
- Use `// --- Title Case` to split code into sections.
- Use `// @-- Optional Title` for attribute groups that use `:`.
- Use `// TODO(name):` for TODOs. `// TODO:` is also fine, but the name version is preferred.

## Names

- Structs, classes and enums use PascalCase: `List`, `Arena`, `Rgba`, `GVec2`.
- Generic types are prefixed with "G" when the name without the prefix is reserved for a specific type: `Vec2` -> `GVec2!float`.
- Aliases and templates use PascalCase or camelCase based on what they point to.
- Aliases to `typeof(this)` are called `This`.
- Custom attributes use camelCase: `hiddenMember`, `requiredMember`.
- Enum variants use camelCase: `none`, `some`, `topLeft`.
- Enums get a base type, like `enum Foo : int`. One-line constants can skip it: `enum foo = 32`.
- Mixin templates use camelCase: `typed`, `runGame`.
- Functions use camelCase: `findListCapacity`, `toForeignSlice`.
- Variables use camelCase: `position`, `tileSize`.
- Constants use camelCase: `pi`, `epsilon`, `white`.
- Constants are prefixed with "default" + group when the name without the prefix is too generic: `defaultEngineTitle`, `defaultAsciiFmtArgStr`.
- Internal names use an underscore prefix: `_engineState`, `_swizzleN`, `_swizzleC`.
- Prefer a single underscore in most cases.
- Avoid `private`. It's allowed in some cases, but prefer the `_` prefix instead.
- Common temporary loop variable names: `i`, `j`, `k`, `x`, `y`, `z`, `n`, `c`, `e`, `index`, `item`.
- Acronyms like CSV, JSON and EOL are treated as regular names: `Csv`, `Json`, `Eol` in PascalCase, and `csv`, `json`, `eol` in camelCase.

## Struct & Class Layout

Organize members in this order:

1. Variables
2. Aliases
3. Enums
4. Structs and classes (implementation)
5. Constructors (implementation)
6. Methods (implementation)

Use `alias this = thing;`, not the old `alias thing this;` syntax.
`alias this` counts as a variable, so it goes with the variables.
`@disable this();` is the first constructor (if it exists).

## Module Layout

Each module should:

1. Start with a header comment (copyright, license, etc.).
2. Define the module name.
3. Import dependencies.
4. Define versions/configurations.
5. Define the module body.

The header usually looks like this:

```d
// ---
// Copyright 2026 Alexandros F. G. Kapretsos
// SPDX-License-Identifier: MIT
// Email: alexandroskapretsos@gmail.com
// Project: https://github.com/Kapendev/parin
// ---
```

The body follows this order:

1. Variables
2. Aliases
3. Enums
4. Structs and classes (implementation)
5. Functions (implementation)

The only exception is a type like this:

```d
// NOTE: Writing `Attached!Camera(camera)` would look bad, so a function is used.
struct _Attached(T) {
    T* _attachedObject;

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
```

Here it's fine to put functions after the struct and then continue with more structs or classes.

- Variables: mutable variables come before immutable ones.
- Enums: single enums come before enum groups.
- Never use selective imports.
- Prefer normal imports, use named imports when needed.
- For C bindings, it is almost always preferred to use named imports in library code.
- Put unit tests (`unittest`) at the bottom of the module. Putting them at the end of a section is also fine. A comment above a `unittest` block is fine when it helps.

## Project Layout

- Avoid cross-module dependencies.
- Keep the module dependency count low.
- Prefer big modules that include everything over many small modules that split things into groups.
- Source file names are short, lowercase, and have no underscores: `types.d`, `microui.d`.
- Examples are the exception: `_NNN_name.d`, like `_001_hello.d`.

## Formatting

- Indent with 4 spaces, never tabs.
- A one-line `if`, `for` or `while` can skip braces: `if (thing) return;`.
- `if (thing) switch (u) {...}` is fine.
- Always put a space after `version`, `scope` and `with`: `version (X)`.
- Put a space before the value being cast: `cast(int) x`.
- Write `extern(C)` and `pragma(...)` without a space: `extern(C)`, not `extern (C)`.
- Prefer `foreach`. Other loops are fine when needed, and `goto` is fine when needed.

## Attributes & Pragmas

- Put attributes and pragmas on a different line than the function or type definition.
- Group attributes with `:` at the start of an implementation section (see structs, classes and modules).
- Inside structs and classes, prefer `:` to keep the indentation flat. Use `{}` when it's needed, like for attributes that only apply to a few declarations.
- Add a `// @--` comment above every `:`, including inside structs and classes.
- Function aliases go inside attribute groups, even if there's only one function.
- Preferred order: `@safe nothrow @nogc pragma(xyz) @customAttribute`.
- Never use the `pure` attribute.
- If a function accepts a callback, don't add `@nogc` just because the function itself doesn't allocate.
- Attributes are mainly for library code, not application code.

## Asserts

- Avoid runtime asserts, except `assert(0, ...)` for invalid API usage.
- Be explicit about functions that assert by using a name that makes it obvious, like `getOrAssert`.
- Use `assert(0, ...)`, not `assert(false, ...)`.
