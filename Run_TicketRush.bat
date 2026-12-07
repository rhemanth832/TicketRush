@echo off
setlocal DisableDelayedExpansion
title TicketRush Launcher
set "PATH=%LOCALAPPDATA%\Programs\DockerDesktop\resources\bin;%ProgramFiles%\Docker\Docker\resources\bin;%PATH%"
set "PROJECT=%USERPROFILE%\Downloads\TicketRush-main"
if exist "%~dp0docker-compose.yml" set "PROJECT=%~dp0"
cd /d "%PROJECT%" || goto :fail
if not exist docker-compose.yml goto :fail
where docker >nul 2>&1 || goto :fail
if not exist .env (
  >.env echo JWT_SECRET=local-only-change-this-jwt-secret-32-chars-minimum
  >>.env echo TICKET_SECRET=local-only-change-this-ticket-secret-32-chars-minimum
  >>.env echo ADMIN_EMAIL=admin@ticketrush.local
  >>.env echo ADMIN_PASSWORD=TicketRushLocal2026!
  >>.env echo POSTGRES_USER=ticketrush
  >>.env echo POSTGRES_PASSWORD=ticketrush
  >>.env echo POSTGRES_DB=ticketrush
  >>.env echo CORS_ORIGIN=http://localhost:4000
  >>.env echo PAYMENT_MODE=sandbox
)
docker info >nul 2>&1 && goto :engine_ready
if exist "%LOCALAPPDATA%\Programs\DockerDesktop\Docker Desktop.exe" (
  start "" "%LOCALAPPDATA%\Programs\DockerDesktop\Docker Desktop.exe"
) else if exist "%ProgramFiles%\Docker\Docker\Docker Desktop.exe" (
  start "" "%ProgramFiles%\Docker\Docker\Docker Desktop.exe"
)
echo Waiting for Docker Engine...
for /l %%I in (1,1,60) do (
  docker info >nul 2>&1 && goto :engine_ready
  timeout /t 3 /nobreak >nul
)
goto :fail
:engine_ready
echo Validating and starting TicketRush...
docker compose config --quiet || goto :fail
docker compose up --build -d || goto :fail
docker compose ps -a
where curl.exe >nul 2>&1 || goto :manual
echo Checking API readiness...
for /l %%I in (1,1,60) do (
  curl.exe -fsS --max-time 3 http://localhost:4000/api/health >nul 2>&1 && goto :ready
  timeout /t 3 /nobreak >nul
)
goto :fail
:ready
echo TicketRush is ready: http://localhost:4000
start "" "http://localhost:4000"
echo Containers will keep running after this window closes.
pause
exit /b 0
:manual
echo Containers started. Check http://localhost:4000 when API is ready.
pause
exit /b 0
:fail
echo Launch failed. Check the messages above and Docker Desktop.
if exist docker-compose.yml (
  docker compose ps -a
  docker compose logs --tail 60
)
pause
exit /b 1
