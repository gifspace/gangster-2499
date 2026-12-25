@echo off
title 2499 Gangster - Web Deploy Helper
cd /d "%~dp0"

echo ==============================================================
echo   2499 Gangster - Deploy Web PWA (Netlify / Cloudflare / GitHub)
echo ==============================================================
echo   [1] Export Web + Deploy to Netlify (npx netlify-cli)
echo   [2] Export Web + Deploy to Cloudflare Pages (npx wrangler)
echo   [3] Push to GitHub (GitHub Actions exports + deploys on cloud)
echo ==============================================================
set /p MODE="Choose option (1-3): "

if "%MODE%"=="1" goto DEPLOY_NETLIFY
if "%MODE%"=="2" goto DEPLOY_CLOUDFLARE
if "%MODE%"=="3" goto PUSH_GITHUB
echo Invalid choice.
pause
exit /b 0

:ENSURE_BUILD
if not exist "build\web" mkdir "build\web"
echo Re-exporting latest Single-Threaded Web PWA to build\web...
godot_console --headless --path "%~dp0." --export-release "Web" build/web/index.html
if errorlevel 1 (
    echo.
    echo [ERROR] Export failed! Make sure "Web Single-Threaded" template 4.8.stable is installed.
    echo         In Godot Editor: Editor ^> Manage Export Templates ^> Go Online ^> Web Single-Threaded.
    pause
    exit /b 1
)
exit /b 0

:DEPLOY_NETLIFY
call :ENSURE_BUILD
if errorlevel 1 exit /b 1
echo Deploying build\web to Netlify...
call npx --yes netlify-cli deploy --prod --dir=build/web
pause
exit /b 0

:DEPLOY_CLOUDFLARE
call :ENSURE_BUILD
if errorlevel 1 exit /b 1
echo Packaging build\web for Cloudflare Pages (^<= 25 MiB/file)...
python tools\prepare_cf_pages.py build/web build/cf-pages --force-gz
if errorlevel 1 exit /b 1
echo Deploying build\cf-pages to Cloudflare Pages...
call npx --yes wrangler pages deploy build/cf-pages --project-name=gangster-2499
pause
exit /b 0

:PUSH_GITHUB
if not exist ".git" (
    git init -b main
)
git add .
git commit -m "Update Web PWA and GitHub Actions workflow"
git remote get-url origin >nul 2>&1
if errorlevel 1 (
    echo Creating GitHub repo and pushing...
    gh repo create gangster-2499 --private --source=. --remote=origin --push
) else (
    echo Pushing latest changes to GitHub...
    git push origin main
)
echo.
echo Done! Check GitHub Actions tab for build/web artifact or Cloudflare deploy.
pause
exit /b 0
