@echo off
rem Lanzador Windows para conf_ssh_antigravity (delega en el .ps1 de esta carpeta)
setlocal
powershell -ExecutionPolicy Bypass -File "%~dp0conf-ssh-antigravity.ps1" %*
exit /b %ERRORLEVEL%
