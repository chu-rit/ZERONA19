@echo off
cd /d %~dp0
call import-assets.bat
cd /d %~dp0godot
"C:\Users\churi\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --headless --path . --export-release Web ../docs/index.html > ../export.log 2>&1
copy /y assets\fonts\Galmuri11.ttf ..\docs\Galmuri11.ttf >nul
