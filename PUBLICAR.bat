@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion
cd /d "%~dp0"
title Publicar o site do Mathias

echo(
echo  ============================================
echo    PUBLICAR O SITE DO MATHIAS
echo  ============================================
echo(

rem ---------- 1. localizar o Git ----------
rem O instalador nem sempre poe o Git no PATH. Procuramos nos lugares padrao
rem (instalacao para todos os usuarios e instalacao so para o seu usuario) e,
rem achando, acrescentamos a pasta ao PATH desta janela. Dai em diante o resto
rem do arquivo chama "git" normalmente.
where git >nul 2>&1
if not errorlevel 1 goto git_ok

set "P86=%ProgramFiles(x86)%"
set "GITDIR="
if exist "%ProgramFiles%\Git\cmd\git.exe"          set "GITDIR=%ProgramFiles%\Git\cmd"
if not defined GITDIR if exist "%P86%\Git\cmd\git.exe" set "GITDIR=%P86%\Git\cmd"
if not defined GITDIR if exist "%LOCALAPPDATA%\Programs\Git\cmd\git.exe" set "GITDIR=%LOCALAPPDATA%\Programs\Git\cmd"
if not defined GITDIR if exist "C:\Program Files\Git\cmd\git.exe" set "GITDIR=C:\Program Files\Git\cmd"
if not defined GITDIR goto sem_git

set "PATH=%GITDIR%;%PATH%"
echo  Git encontrado em  %GITDIR%
echo(

:git_ok

rem ---------- 2. identidade do Git ----------
set "GITNOME="
for /f "delims=" %%A in ('git config --global user.name 2^>nul') do set "GITNOME=%%A"
if defined GITNOME goto identidade_ok

echo  Primeira vez neste computador. O Git precisa saber quem assina as alteracoes.
echo(
set /p "NOME=   Seu nome: "
set /p "EMAIL=   Seu e-mail do GitHub: "
if "!NOME!"=="" goto cancelado
git config --global user.name "!NOME!"
git config --global user.email "!EMAIL!"
echo(
echo  Anotado.
echo(

:identidade_ok

rem ---------- 3. o repositorio ja esta conectado? ----------
set "PRIMEIRAVEZ="
if exist ".git" goto repo_ok

set "PRIMEIRAVEZ=1"
echo  Este e o primeiro envio. Antes de continuar, crie o repositorio no GitHub:
echo(
echo     1. Abra  https://github.com/new
echo     2. Repository name:  mathias-site
echo     3. Marque  Public
echo     4. NAO marque "Add a README file" — o repositorio precisa nascer vazio
echo     5. Clique em  Create repository
echo     6. Copie a URL que aparece na tela seguinte, algo como
echo        https://github.com/SEU-USUARIO/mathias-site.git
echo(
set /p "URL=   Cole a URL aqui e tecle Enter: "
if "!URL!"=="" goto cancelado

git init -q
git branch -M main
git remote add origin "!URL!"
echo(
echo  Repositorio conectado.
echo(

:repo_ok

rem ---------- 4. ha algo para enviar? ----------
rem Um envio anterior pode ter parado no meio. Desfaz a parada e volta ao ultimo
rem estado salvo: o que ja estava salvo continua salvo e segue neste envio.
if exist ".git\rebase-merge" goto destravar
if exist ".git\rebase-apply" goto destravar
if exist ".git\MERGE_HEAD" git merge --abort
goto verificar

:destravar
echo  O envio anterior parou no meio. Destravando...
rem Volta para a "main" e recupera os arquivos salvos nela, menos este aqui, que
rem esta em uso e nao pode ser regravado enquanto roda.
git rebase --quit
git symbolic-ref HEAD refs/heads/main
git reset -q
git checkout -q HEAD -- . ":(exclude)PUBLICAR.bat"
if errorlevel 1 goto erro_junta
echo(

:verificar
echo  Verificando o que mudou...
git add -A

set "MUDOU="
for /f "delims=" %%A in ('git status --porcelain 2^>nul') do set "MUDOU=1"
if not defined MUDOU goto enviar

echo(
git status --short
echo(

set "MSG="
set /p "MSG=   Descreva a mudanca (ou so tecle Enter): "
if "!MSG!"=="" set "MSG=Atualiza o site"

git commit -q -m "!MSG!"
if errorlevel 1 git commit -q -m "Atualiza o site"
if errorlevel 1 goto erro_junta

rem ---------- 5. enviar ----------
:enviar
echo(
echo  Enviando para o GitHub...
echo  Se abrir uma janela pedindo login, entre com a sua conta do GitHub.
echo(
if defined PRIMEIRAVEZ goto empurrar

set "TENTATIVA=0"
:tentar
set /a TENTATIVA+=1
git fetch -q origin main
if errorlevel 1 goto erro_push

rem Quantas mudancas ha aqui que o GitHub nao tem, e o contrario.
set "AQUI=0"
set "LA=0"
for /f %%A in ('git rev-list --count origin/main..HEAD') do set "AQUI=%%A"
for /f %%A in ('git rev-list --count HEAD..origin/main') do set "LA=%%A"
if "!LA!"=="0" goto junto

rem O GitHub atualiza os numeros dos videos todo dia. "merge" traz so essas
rem mudancas; o antigo "pull --rebase" regravava todos os arquivos e travava.
echo  Trazendo as atualizacoes automaticas do GitHub...
git merge -q --no-edit origin/main
if not errorlevel 1 goto junto

rem Se o unico conflito for o alcance dos videos, vale o do GitHub, mais recente.
git checkout --theirs -- dados/alcance.json >nul 2>&1
git add dados/alcance.json >nul 2>&1
git commit -q --no-edit
if errorlevel 1 goto erro_junta

:junto
if "!AQUI!"=="0" goto nada_mudou

:empurrar
git push -u origin main
if not errorlevel 1 goto sucesso
if defined PRIMEIRAVEZ goto erro_push
if !TENTATIVA! LSS 3 goto tentar
goto erro_push

rem ============================================================
:sucesso
echo(
echo  ============================================
echo    PRONTO. Arquivos enviados.
echo  ============================================
echo(
for /f "delims=" %%A in ('git remote get-url origin 2^>nul') do set "REMOTO=%%A"
echo    Repositorio:  !REMOTO!
echo(
if not defined PRIMEIRAVEZ goto fim_ok

echo    FALTA UM PASSO, so desta primeira vez:
echo(
echo     1. Abra o repositorio no GitHub
echo     2. Va em  Settings  ^>  Pages
echo     3. Em "Source", escolha  Deploy from a branch
echo     4. Branch:  main   /  Pasta:  / (root)   e clique em Save
echo     5. Espere um minuto e recarregue a pagina: o endereco do site aparece la
echo(
echo    Das proximas vezes, basta rodar este arquivo de novo.
echo(
goto fim

:fim_ok
echo    O site publicado se atualiza em cerca de um minuto.
echo(
goto fim

rem ============================================================
:nada_mudou
echo(
echo  Nada mudou desde o ultimo envio. Nao ha o que publicar.
echo(
goto fim

:sem_git
echo  [X] Nao encontrei o Git neste computador.
echo(
echo      Procurei no PATH e nestas pastas:
echo        %ProgramFiles%\Git\cmd\git.exe
echo        %LOCALAPPDATA%\Programs\Git\cmd\git.exe
echo(
echo      Se o Git nao estiver instalado:
echo        1. Baixe em  https://git-scm.com/download/win
echo        2. Instale aceitando todas as opcoes padrao
echo        3. Feche esta janela e rode este arquivo de novo
echo(
echo      Se ele estiver instalado em outro lugar, abra este arquivo no Bloco
echo      de Notas e acrescente o caminho na lista do topo.
echo(
goto fim

:erro_junta
git merge --abort >nul 2>&1
echo(
echo  [X] O mesmo arquivo foi mudado aqui e no GitHub, e nao consegui juntar.
echo      Nada foi perdido: suas alteracoes estao salvas neste computador.
echo      Mande uma foto desta tela para quem cuida do site.
echo(
git status --short
goto fim

:erro_push
echo(
echo  [X] O envio falhou. Causas mais comuns:
echo(
echo      - A URL do repositorio esta errada.
echo        Confira com:  git remote -v
echo        Para corrigir:  git remote set-url origin URL-CERTA
echo(
echo      - O login do GitHub foi recusado ou cancelado.
echo        Rode este arquivo de novo e complete o login no navegador.
echo(
echo      Suas alteracoes continuam salvas neste computador.
echo(
goto fim

:cancelado
echo(
echo  Cancelado. Nada foi enviado.
echo(

:fim
echo(
pause
endlocal
