@echo off
start "" /min node "%~dp0web-chat.js"
timeout /t 1 /nobreak >nul
start "" http://localhost:3000
