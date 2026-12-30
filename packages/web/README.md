# Web

A helper script to assist with the web export process.

**Running the script with DUB**, inside the project folder:

```sh
dub run parin:web -- -betterc
```

**Without DUB**:

```sh
ldc2 -J=parin_package/packages/web/source -run parin_package/packages/web/source/app.d -betterc
# Or: opend -run parin_package/packages/web/source/app.d -betterc
```
