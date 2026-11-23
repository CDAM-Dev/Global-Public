@echo off
rem ============================================================================
rem  CDAM : LE lanceur a poser une fois sur le poste ou la VM (bureau, raccourci).
rem  Il ne change jamais. A chaque double-clic :
rem    1. il recupere la derniere version du depot PUBLIC des lanceurs (sans compte
rem       GitHub : git s'il est installe, sinon telechargement de l'archive) ;
rem    2. il passe la main a lanceur\lancer.bat de ce depot : menu des applis,
rem       jeton GitHub (lecture seule) pour les depots prives, lancement.
rem  Ajouter ou modifier une appli : dans le depot public, jamais ici.
rem
rem  Reglages facultatifs (setx pour les fixer une fois pour toutes) :
rem    CDAM_PUBLIC_DEPOT   proprietaire/nom du depot public  defaut ci-dessous
rem    CDAM_PUBLIC_DOSSIER ou le garder                       defaut %LOCALAPPDATA%\CDAM\public
rem ============================================================================
setlocal EnableExtensions
set "DEPOT=CDAM-Dev/Global-Public"
if defined CDAM_PUBLIC_DEPOT set "DEPOT=%CDAM_PUBLIC_DEPOT%"
set "DOSSIER=%LOCALAPPDATA%\CDAM\public"
if defined CDAM_PUBLIC_DOSSIER set "DOSSIER=%CDAM_PUBLIC_DOSSIER%"

where git >nul 2>nul
if errorlevel 1 goto :archive
if exist "%DOSSIER%\.git" (
  git -C "%DOSSIER%" -c credential.helper= fetch -q --depth 1 origin main >nul 2>nul && git -C "%DOSSIER%" reset -q --hard origin/main >nul 2>nul
) else (
  if exist "%DOSSIER%" rmdir /s /q "%DOSSIER%"
  git -c credential.helper= clone -q --depth 1 "https://github.com/%DEPOT%.git" "%DOSSIER%" >nul 2>nul
)
goto :lancer

:archive
rem pas de git sur le poste : archive zip du depot public
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; $z=Join-Path $env:TEMP 'cdam_public.zip'; $t=Join-Path $env:TEMP 'cdam_public_x';" ^
  "Invoke-WebRequest -UseBasicParsing -Uri ('https://codeload.github.com/' + $env:DEPOT + '/zip/refs/heads/main') -OutFile $z;" ^
  "if (Test-Path $t) { Remove-Item $t -Recurse -Force }; Expand-Archive $z $t;" ^
  "$s=Get-ChildItem $t | Select-Object -First 1; if (Test-Path $env:DOSSIER) { Remove-Item $env:DOSSIER -Recurse -Force };" ^
  "New-Item -ItemType Directory -Force (Split-Path $env:DOSSIER) | Out-Null; Move-Item $s.FullName $env:DOSSIER" >nul 2>nul

:lancer
if not exist "%DOSSIER%\lanceur\lancer.bat" (
  echo.
  echo  Le depot public des lanceurs est injoignable et aucune copie n'est presente.
  echo  Verifier la connexion internet ^(ou le proxy^), puis relancer.
  echo  Depot : https://github.com/%DEPOT%
  pause
  exit /b 1
)
call "%DOSSIER%\lanceur\lancer.bat" %*
