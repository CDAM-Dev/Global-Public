@echo off
rem Menu des applis CDAM : le travail est fait par lancer.ps1 (meme dossier).
rem Usage : lancer.bat            menu
rem         lancer.bat scraper    lance directement l'appli " scraper " (id de applis.csv)
rem         lancer.bat --jeton    (re)saisir le jeton GitHub
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0lancer.ps1" %*
if errorlevel 1 pause
