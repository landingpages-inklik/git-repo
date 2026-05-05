@echo off
setlocal enabledelayedexpansion

:: --- STEP 0: Refresh GitHub CLI auth ---
::echo Refreshing GitHub CLI authentication with delete_repo scope...
::gh auth refresh -h github.com -s delete_repo

:: --- STEP 0: Check GitHub CLI auth status ---
echo Checking GitHub authentication...

gh auth status >nul 2>&1

if errorlevel 1 (
    echo Not authenticated. Starting login...
    gh auth login
) else (
    echo Already authenticated.
)




:: --- STEP 1: Ask user what to do ---
echo.
echo 1. Create a new repository
echo 2. Delete existing repository
set /p CHOICE=Enter your choice (1 or 2):

if "%CHOICE%"=="1" goto CREATE_REPO
if "%CHOICE%"=="2" goto DELETE_REPO

echo Invalid choice.
pause
exit /b

:CREATE_REPO
echo.
set /p REPO_NAME=Enter the new repository name:

:: ❗ Fix 1: Empty name check
if "%REPO_NAME%"=="" (
    echo Repo name cannot be empty!
    pause
    exit /b
)

:: ❗ Fix 2: Folder already exists check
if exist "%REPO_NAME%" (
    echo Folder "%REPO_NAME%" already exists!
    pause
    exit /b
)

:: Create folder and navigate into it
mkdir "%REPO_NAME%"
cd "%REPO_NAME%"

git init
git branch -M main

:: Create sample index.html
echo ^<h1^>Hello World from %REPO_NAME%^</h1^> > index.html
echo ^<h2^>Hello World 1 ^</h2^> >> index.html
echo ^<h3^>Hello World 2 %REPO_NAME%^</h3^> >> index.html

git add .
git commit -m "Initial commit"

gh repo create %REPO_NAME% --public --source=. --remote=origin --push

echo.
echo Repository "%REPO_NAME%" created and pushed to GitHub!
pause
exit /b


:DELETE_REPO
echo.
echo Fetching your repositories...

:: Step 1: Save output to file (no CMD parsing issues)
gh repo list landingpages-inklik --limit 100 --json name,visibility -q ".[] | [.name, .visibility] | @tsv" > repos.txt

set COUNT=0

:: Step 2: Read safely
for /f "tokens=1,2" %%A in (repos.txt) do (
    set /a COUNT+=1
    set REPO!COUNT!=%%A
    set VIS!COUNT!=%%B
    echo !COUNT!. %%A [%%B]
)

del repos.txt

if %COUNT%==0 (
    echo No repositories found.
    pause
    exit /b
)

echo.
set /p SELECTION=Enter numbers of repositories to delete (e.g., 1 3 5):

echo.
echo You selected: %SELECTION%
set /p CONFIRM=Type YES to confirm deletion:

if /i not "%CONFIRM%"=="YES" (
    echo Deletion cancelled.
    pause
    exit /b
)

for %%N in (%SELECTION%) do (
    set REPO_NAME=!REPO%%N!
    if defined REPO_NAME (
        echo Deleting repository: !REPO_NAME!
        gh repo delete landingpages-inklik/!REPO_NAME! --confirm
    ) else (
        echo Invalid selection: %%N
    )
)

echo.
echo Finished processing selected repositories.
pause
exit /b