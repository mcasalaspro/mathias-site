@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo Desfazendo o envio que travou...
git rebase --abort 2>nul
git merge --abort 2>nul
echo Baixando a versao atual do GitHub...
git fetch origin
git reset --hard origin/main
if not exist atualizacao-1512.zip (
  echo.
  echo Coloque o arquivo atualizacao-1512.zip nesta pasta e rode de novo.
  pause
  exit /b 1
)
echo Aplicando as alteracoes do dia 15/12...
tar -xf atualizacao-1512.zip
echo.
echo Pronto. Agora rode o PUBLICAR.bat normalmente.
pause
