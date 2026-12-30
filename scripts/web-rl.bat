@echo off
setlocal

set parin_package_path=.\parin_package

ldc2 -J=%parin_package_path%\packages\web-rl\source -run %parin_package_path%\packages\web-rl\source\app.d %1

endlocal
