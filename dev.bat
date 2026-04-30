@echo off
REM NOVA Sequence - Developer Workflow Script
REM Usage: dev.bat [command] [options]

setlocal enabledelayedexpansion

REM Auto-detect Flutter SDK
if exist "C:\Projects\NovelSequenceApp\flutter-sdk\flutter\bin\flutter.bat" (
    set "FLUTTER_DIR=C:\Projects\NovelSequenceApp\flutter-sdk\flutter"
) else if exist "C:\Projects\NovelSequenceApp\flutter-sdk2\flutter\bin\flutter.bat" (
    set "FLUTTER_DIR=C:\Projects\NovelSequenceApp\flutter-sdk2\flutter"
) else (
    echo ERROR: Flutter SDK not found
    exit /b 1
)

set "PROJECT_DIR=C:\Projects\NovelSequenceApp\nova_sequence"
set "SERVER_SCRIPT=C:\Projects\NovelSequenceApp\run_server.ps1"

if "%1"=="" goto usage
if "%1"=="build" goto build
if "%1"=="analyze" goto analyze
if "%1"=="test" goto test
if "%1"=="test:watch" goto test_watch
if "%1"=="web" goto web
if "%1"=="run:web" goto run_web
if "%1"=="serve" goto serve
if "%1"=="serve:9001" goto serve_9001
if "%1"=="serve:9002" goto serve_9002
if "%1"=="all" goto all
if "%1"=="clean" goto clean
goto usage

:usage
echo.
echo NOVA Sequence Developer Commands:
echo =================================
echo   dev.bat analyze        - Run flutter analyze
echo   dev.bat test           - Run tests
echo   dev.bat test:watch   - Run tests in watch mode
echo   dev.bat web           - Build for web
echo   dev.bat run:web       - Run Flutter web server on port 8080
echo   dev.bat serve         - Build and serve on port 9001
echo   dev.bat serve:9002  - Build and serve on port 9002
echo   dev.bat all           - Full workflow (analyze, test, build)
echo   dev.bat clean         - Clean build artifacts
echo.
goto end

:build
echo Building for iOS simulator...
call "%FLUTTER_DIR%\bin\flutter.bat" build ios --simulator --no-codesign
goto end

:analyze
echo Running Flutter analyze...
cd /d "%PROJECT_DIR%"
call "%FLUTTER_DIR%\bin\flutter.bat" analyze
goto end

:test
echo Running tests...
cd /d "%PROJECT_DIR%"
call "%FLUTTER_DIR%\bin\flutter.bat" test
goto end

:test_watch
echo Running tests in watch mode...
cd /d "%PROJECT_DIR%"
call "%FLUTTER_DIR%\bin\flutter.bat" test --watch
goto end

:web
echo Building for web...
cd /d "%PROJECT_DIR%"
call "%FLUTTER_DIR%\bin\flutter.bat" build web --release
goto end

:run_web
echo Running Flutter web server on port 8080...
cd /d "%PROJECT_DIR%"
call "%FLUTTER_DIR%\bin\flutter.bat" run -d web-server --web-port 8080
goto end

:serve
echo Building for web...
cd /d "%PROJECT_DIR%"
call "%FLUTTER_DIR%\bin\flutter.bat" build web --release
echo.
echo Starting server on port 9001...
powershell -ExecutionPolicy Bypass -File "%SERVER_SCRIPT%" 9001
goto end

:serve_9001
echo Building for web...
cd /d "%PROJECT_DIR%"
call "%FLUTTER_DIR%\bin\flutter.bat" build web --release
echo.
echo Starting server on port 9001...
powershell -ExecutionPolicy Bypass -File "%SERVER_SCRIPT%" 9001
goto end

:serve_9002
echo Building for web...
cd /d "%PROJECT_DIR%"
call "%FLUTTER_DIR%\bin\flutter.bat" build web --release
echo.
echo Starting server on port 9002...
powershell -ExecutionPolicy Bypass -File "%SERVER_SCRIPT%" 9002
goto end

:clean
echo Cleaning build artifacts...
cd /d "%PROJECT_DIR%"
call "%FLUTTER_DIR%\bin\flutter.bat" clean
goto end

:all
echo ========================================
echo Full Workflow: Analyze ^-> Test ^-> Build
echo ========================================
cd /d "%PROJECT_DIR%"
echo.
echo [1/3] Running flutter analyze...
call "%FLUTTER_DIR%\bin\flutter.bat" analyze
if errorlevel 1 (
    echo Analyze failed - stopping
    goto end
)
echo.
echo [2/3] Running tests...
call "%FLUTTER_DIR%\bin\flutter.bat" test
if errorlevel 1 (
    echo Tests failed - stopping
    goto end
)
echo.
echo [3/3] Building web...
call "%FLUTTER_DIR%\bin\flutter.bat" build web --release
if errorlevel 1 (
    echo Build failed
    goto end
)
echo.
echo ========================================
echo SUCCESS: All checks passed
echo ========================================
goto end

:end
endlocal
