@echo off
pushd %~dp0

set v=%CD%\config.ini
for /F "usebackq eol=[ tokens=* delims=" %%a in ("%v%") do (
    set "%%a"
)

title %title% - mini server

echo **** CLOSE THIS WINDOW TO STOP EOS WEB SERVER ****
echo:
echo IF YOUR BROWSER DIDN'T AUTOMATICALLY START, NAVIGATE TO:
echo http://%host%:%port%
echo:

explorer "http://%host%:%port%/"
"%cd%\spark\win32\spark.exe" -deny="/spark" -address="%host%" -port="%port%" ./
