chcp 65001 > NUL
@echo off

@REM これはStyleBertVits2のインストーラーbatをcoffin399さんが不具合修正したものを一部追記したbatです
@REM StyleBertVits2 https://github.com/litagin02/Style-Bert-VITS2
@REM 244 Python 3.10.x環境でのインストールエラーと解決方法 https://github.com/litagin02/Style-Bert-VITS2/issues/224

@REM エラーコードを遅延評価するために設定
setlocal enabledelayedexpansion

@REM PowerShellのコマンド
set PS_CMD=PowerShell -Version 5.1 -ExecutionPolicy Bypass

@REM PortableGitのURLと保存先
set DL_URL=https://github.com/git-for-windows/git/releases/download/v2.44.0.windows.1/PortableGit-2.44.0-64-bit.7z.exe
set DL_DST=%~dp0lib\PortableGit-2.44.0-64-bit.7z.exe

@REM Style-Bert-VITS2のリポジトリURL
set REPO_URL=https://github.com/litagin02/Style-Bert-VITS2

@REM カレントディレクトリをbatファイルのディレクトリに変更
pushd %~dp0

@REM yml書き換え用パス
set "BASE=%~dp0"
set "YML=%BASE%Style-Bert-VITS2\default_config.yml"

@REM lib フォルダがなければ作成
if not exist lib\ ( mkdir lib )

echo ========================================
echo Style-Bert-VITS2 Setup Script
echo ========================================
echo REPO_URL: %REPO_URL%
echo ========================================
echo.

@REM ===========================================
@REM Git のインストール確認
@REM ===========================================
echo --------------------------------------------------
echo [1/6] Checking Git Installation...
echo --------------------------------------------------
git --version >NUL 2>&1
if !errorlevel! neq 0 (
	echo Git is not installed. Downloading PortableGit...
	
	if not exist "%DL_DST%" (
		echo Downloading from: %DL_URL%
		curl -L "%DL_URL%" -o "%DL_DST%"
		if !errorlevel! neq 0 (
			echo ERROR: Failed to download PortableGit
			pause
			popd
			exit /b 1
		)
	) else (
		echo PortableGit archive already exists. Skipping download.
	)

	echo Extracting PortableGit...
	"%DL_DST%" -y -o"%~dp0lib\PortableGit"
	if !errorlevel! neq 0 (
		echo ERROR: Failed to extract PortableGit
		pause
		popd
		exit /b 1
	)

	echo Cleaning up installer...
	del "%DL_DST%"

	echo Setting up PATH...
	set "PATH=%~dp0lib\PortableGit\bin;%PATH%"
	
	git --version
	if !errorlevel! neq 0 (
		echo ERROR: Git installation failed
		pause
		popd
		exit /b 1
	)
	echo Git installed successfully.
) else (
	echo Git is already installed.
)
echo.

@REM ===========================================
@REM Python のインストール確認
@REM ===========================================
echo --------------------------------------------------
echo [2/6] Checking Python Installation...
echo --------------------------------------------------

@REM システムにインストールされているPythonを確認
python --version >NUL 2>&1
if !errorlevel! equ 0 (
	echo Found system Python:
	python --version
	
	@REM バージョン確認（3.10.x であることを確認）
	for /f "tokens=2" %%i in ('python --version 2^>^&1') do set PYTHON_VERSION=%%i
	echo Detected Python version: !PYTHON_VERSION!
	
	@REM 3.10.x かどうかチェック
	echo !PYTHON_VERSION! | findstr /b "3.10." >NUL
	if !errorlevel! equ 0 (
		echo Python 3.10.x detected. This version is compatible.
		set PYTHON_CMD=python
		goto :python_ready
	) else (
		echo WARNING: Python !PYTHON_VERSION! detected.
		echo Style-Bert-VITS2 requires Python 3.10.x
		echo Searching for Python 3.10 specifically...
	)
)

@REM py ランチャーでPython 3.10を探す
py -3.10 --version >NUL 2>&1
if !errorlevel! equ 0 (
	echo Found Python 3.10 via py launcher:
	py -3.10 --version
	set PYTHON_CMD=py -3.10
	goto :python_ready
)

@REM python3.10 コマンドを試す
python3.10 --version >NUL 2>&1
if !errorlevel! equ 0 (
	echo Found Python 3.10:
	python3.10 --version
	set PYTHON_CMD=python3.10
	goto :python_ready
)

@REM Python 3.10が見つからない場合
echo ERROR: Python 3.10.x not found on your system.
echo.
echo Please install Python 3.10.x from https://www.python.org/downloads/
echo After installation, run this script again.
echo.
pause
popd
exit /b 1

:python_ready
echo Using Python command: !PYTHON_CMD!
echo.

@REM ===========================================
@REM リポジトリのクローン
@REM ===========================================
echo --------------------------------------------------
echo [3/6] Cloning Style-Bert-VITS2 repository...
echo --------------------------------------------------

if exist "Style-Bert-VITS2" (
	echo Repository already exists. Skipping clone.
) else (
	git clone %REPO_URL%
	if !errorlevel! neq 0 (
		echo ERROR: Failed to clone repository
		pause
		popd
		exit /b 1
	)
	echo Repository cloned successfully.
)
echo.

@REM ===========================================
@REM 仮想環境の作成
@REM ===========================================
echo --------------------------------------------------
echo [4/6] Creating Python virtual environment...
echo --------------------------------------------------

pushd Style-Bert-VITS2

if exist "venv" (
	echo Virtual environment already exists. Skipping creation.
) else (
	echo Creating virtual environment with venv...
	!PYTHON_CMD! -m venv venv
	if !errorlevel! neq 0 (
		echo ERROR: Failed to create virtual environment
		echo Trying alternative method with virtualenv...
		!PYTHON_CMD! -m pip install virtualenv
		!PYTHON_CMD! -m virtualenv venv
		if !errorlevel! neq 0 (
			echo ERROR: Failed to create virtual environment with virtualenv
			pause
			popd
			popd
			exit /b 1
		)
	)
	echo Virtual environment created successfully.
)
echo.

@REM ===========================================
@REM 仮想環境のアクティベート
@REM ===========================================
echo --------------------------------------------------
echo [5/6] Activating virtual environment...
echo --------------------------------------------------

if not exist ".\venv\Scripts\activate.bat" (
	echo ERROR: Virtual environment activation script not found
	pause
	popd
	popd
	exit /b 1
)

call ".\venv\Scripts\activate.bat"
if !errorlevel! neq 0 (
	echo ERROR: Failed to activate virtual environment
	pause
	popd
	popd
	exit /b 1
)
echo Virtual environment activated.
echo Current Python:
python --version
echo.

@REM ===========================================
@REM パッケージのインストール
@REM ===========================================
echo --------------------------------------------------
echo [6/6] Installing dependencies...
echo --------------------------------------------------

echo Upgrading pip...
python -m pip install --upgrade pip
if !errorlevel! neq 0 (
	echo WARNING: Failed to upgrade pip, continuing anyway...
)

echo Installing uv package manager...
pip install uv
if !errorlevel! neq 0 (
	echo ERROR: Failed to install uv
	pause
	popd
	popd
	exit /b 1
)

echo Installing PyTorch with CUDA 11.8 support...
echo This may take several minutes, please wait...
uv pip install torch==2.3.1 torchaudio==2.3.1 --index-url https://download.pytorch.org/whl/cu118
if !errorlevel! neq 0 (
	echo ERROR: Failed to install PyTorch
	pause
	popd
	popd
	exit /b 1
)

echo Installing other dependencies from requirements.txt...
if exist requirements.txt (
	echo Fixing package version conflicts...
	
	@REM requirements.txtのバックアップ
	copy requirements.txt requirements.txt.backup >NUL
	
	@REM faster-whisperとavのバージョンを修正
	powershell -Command "(Get-Content requirements.txt) -replace 'faster-whisper==0\.10\.1', 'faster-whisper>=1.0.0' -replace 'av==10\.0\.0', 'av>=12.0.0' | Set-Content requirements.txt.tmp"
	move /y requirements.txt.tmp requirements.txt >NUL
	
	echo Installing with fixed versions...
	echo Installing av first to avoid conflicts...
	pip install "av>=12.0.0"
	if !errorlevel! neq 0 (
		echo ERROR: Failed to install av package
		echo Restoring original requirements.txt...
		move /y requirements.txt.backup requirements.txt >NUL
		pause
		popd
		popd
		exit /b 1
	)
	
	echo Installing faster-whisper...
	pip install "faster-whisper>=1.0.0"
	if !errorlevel! neq 0 (
		echo WARNING: Failed to install faster-whisper, but continuing...
	)
	
	echo Installing remaining dependencies...
	pip install -r requirements.txt
	if !errorlevel! neq 0 (
		echo WARNING: Some packages failed to install
		echo Trying with uv...
		uv pip install -r requirements.txt --no-build
		if !errorlevel! neq 0 (
			echo ERROR: Failed to install all requirements
			echo.
			echo Restoring original requirements.txt...
			move /y requirements.txt.backup requirements.txt >NUL
			pause
			popd
			popd
			exit /b 1
		)
	)
	
	echo Cleaning up backup...
	if exist requirements.txt.backup del requirements.txt.backup
) else (
	echo WARNING: requirements.txt not found, skipping...
)

echo Installing additional required packages...
pip install soxr
if !errorlevel! neq 0 (
	echo WARNING: Failed to install soxr, trying alternative...
	pip install soundfile
)

echo Fixing transformers version for PyTorch 2.3 compatibility...
pip install "transformers<4.47.0"
if !errorlevel! neq 0 (
	echo WARNING: Failed to downgrade transformers
)

echo Verifying installation...
python -c "import soxr; print('soxr:', soxr.__version__)" 2>NUL
if !errorlevel! neq 0 (
	echo WARNING: soxr not found, but continuing...
)

python -c "import transformers; print('transformers:', transformers.__version__)" 2>NUL

echo All dependencies installed successfully.
echo.

@REM ===========================================
@REM モデルのダウンロード
@REM ===========================================
echo --------------------------------------------------
echo Initializing Style-Bert-VITS2...
echo --------------------------------------------------

if exist initialize.py (
	echo Downloading required models...
	python initialize.py
	if !errorlevel! neq 0 (
		echo WARNING: Model initialization failed or incomplete
	) else (
		echo Models downloaded successfully.
	)
) else (
	echo WARNING: initialize.py not found, skipping model download...
)
echo.


@REM ===========================================
@REM ymlの書き換え
@REM ===========================================
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$p='%YML%';" ^
  "$lines=Get-Content -LiteralPath $p -Encoding UTF8;" ^
  "$inServer=$false;" ^
  "for($i=0;$i -lt $lines.Count;$i++){" ^
  "  $line=$lines[$i];" ^
  "  if($line -match '^\s*server\s*:'){ $inServer=$true; continue }" ^
  "  if($inServer){" ^
  "    if($line -match '^\S'){ $inServer=$false }" ^
  "    elseif($line -match '^\s*limit\s*:\s*100\s*$'){ $lines[$i]=($line -replace ':\s*100\s*$',': 500'); $inServer=$false }" ^
  "  }" ^
  "}" ^
  "Set-Content -LiteralPath $p -Value $lines -Encoding UTF8;"

@REM ===========================================
@REM エディターの起動
@REM ===========================================
echo ========================================
echo Setup Complete!
echo ========================================
echo Starting Style-Bert-VITS2 Editor...
echo ========================================
echo.

if exist server_editor.py (
	python server_editor.py --inbrowser
) else (
	echo ERROR: server_editor.py not found
	echo Please check if the repository was cloned correctly.
	pause
)

popd
popd
endlocal