@echo off
where node >nul 2>nul || (
  echo keyshroud needs Node.js 18.19 or newer. Install it with: winget install OpenJS.NodeJS.LTS 1>&2
  exit /b 127
)
node "%~dp0..\dist\cli.js" %*
