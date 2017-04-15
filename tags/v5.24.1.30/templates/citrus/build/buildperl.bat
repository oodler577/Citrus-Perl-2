set TMPDIR=%TEMP%
set PATH=REPLACE_MINGW_PATH;%PATH%
cd REPLACE_CITRUS_BUILD_DIRECTORY

dmake
if %errorlevel% neq 0 exit /b

dmake test
if %errorlevel% neq 0 exit /b

dmake install
