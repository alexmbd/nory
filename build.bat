@echo off
setlocal

set "DIST_DIR=dist"
set "DLL_PATH=external\mpv\lib\windows\libmpv-2.dll"
set "ZIP_DIR=external\mpv\lib\windows"
set "ZIP_PATH=external\mpv\lib\windows\libmpv-2.zip"

if not exist "%DIST_DIR%\" (
    echo -- creating %DIST_DIR% folder
    mkdir "%DIST_DIR%"
    if errorlevel 1 (
        echo -- failed to create %DIST_DIR% folder
        exit /b 1
    )
)

if not exist "%DLL_PATH%" (
    echo -- trying to unzip "%ZIP_PATH%"
    if exist "%ZIP_PATH%" (
        where tar >nul 2>&1
        if %errorlevel% equ 0 (
            tar -xf "%ZIP_PATH%" -C "%ZIP_DIR%"
        ) else (
            echo -- tar is NOT available on this system
        )
    ) else (
        echo -- zip file not found at "%ZIP_PATH%"
        exit /b 1
    )
)

echo -- building executable with odin
odin build src -out:dist\nory.exe

if not exist "%DIST_DIR%\libmpv-2.dll" (
    if not exist "%DLL_PATH%" (
        echo -- source DLL not found at "%DLL_PATH%"
        exit /b 1
    )

    echo -- copying libmpv-2.dll to %DIST_DIR%
    copy /y "%DLL_PATH%" "%DIST_DIR%\" >nul
    if errorlevel 1 (
        echo -- failed to copy libmpv-2.dll
        exit /b 1
    )
    echo -- copied libmpv-2.dll successfully
)

endlocal