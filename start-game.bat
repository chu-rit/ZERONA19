@echo off
rem ZERONA-19 Godot 실행기 - LLM 서버 프록시(node) + 게임 실행
rem llama-server는 게임이 자동으로 띄운다 (game_state.gd)
rem 새 에셋이 있으면 먼저 임포트 — 변경 없으면 수초 스캔만 하고 넘어감
call "%~dp0import-assets.bat"
netstat -an | findstr ":3000 " | findstr LISTENING >nul
if errorlevel 1 start "" /min node "%~dp0web-chat.js"
start "" "C:\Users\churi\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --path "%~dp0godot"
