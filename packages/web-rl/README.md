# Web (raylib)

A helper script to assist with the web export process.
Building for the web also requires [Emscripten](https://emscripten.org/).

**Running the script with DUB**:

```sh
dub run parin:web-rl
```

**Without DUB**:

```sh
ldc2 -J=parin_package/packages/web-rl/source -run parin_package/packages/web-rl/source/app.d
# Or: opend -run parin_package/packages/web-rl/source/app.d
```
