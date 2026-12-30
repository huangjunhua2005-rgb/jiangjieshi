@echo off
chcp 65001 >nul
title 讲解石
cd /d "%~dp0"

rem 检查 Python
where pythonw >nul 2>nul
if errorlevel 1 (
  echo 没找到 Python，请先到 https://www.python.org/downloads/ 安装 Python 3.9 以上版本，
  echo 安装时记得勾选 "Add python.exe to PATH"。
  pause
  exit /b 1
)

rem 检查 Pillow，没有就自动装
python -c "import PIL" >nul 2>nul
if errorlevel 1 (
  echo 首次运行，正在安装 Pillow 库...
  python -m pip install --user pillow
  if errorlevel 1 (
    echo Pillow 安装失败，请检查网络后重试，或手动运行：python -m pip install pillow
    pause
    exit /b 1
  )
)

rem 无窗口启动浮窗
start "" pythonw "%~dp0jiangjieshi.pyw"
echo 讲解石已启动：屏幕右边的头像浮窗，短按截图，长按拖动，右键退出。
timeout /t 2 >nul
