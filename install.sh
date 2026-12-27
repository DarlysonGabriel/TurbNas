#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
IFS=$'\n\t'
VERSION="0.4.1"
FB_VERSION="2.63.23"
RELEASE="https://github.com/filebrowser/filebrowser/releases/download/v2.63.23"
APP_HOME="$HOME/.turbnas"
DB="$APP_HOME/filebrowser.db"
BRANDING="$APP_HOME/branding"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WORK=""

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  RESET=$'\033[0m'; BOLD=$'\033[1m'; DIM=$'\033[2m'
  BLUE=$'\033[38;5;75m'; CYAN=$'\033[38;5;81m'; GREEN=$'\033[38;5;114m'
  YELLOW=$'\033[38;5;221m'; RED=$'\033[38;5;203m'
else
  RESET=""; BOLD=""; DIM=""; BLUE=""; CYAN=""; GREEN=""; YELLOW=""; RED=""
fi

cleanup() { [[ -n "$WORK" && -d "$WORK" ]] && rm -rf -- "$WORK"; }
trap cleanup EXIT
trap 'code=$?; printf "\n%s[erro]%s Falha na linha %s (código %s).\n" "$RED" "$RESET" "$LINENO" "$code" >&2; exit "$code"' ERR
step() { printf '\n%s[%s]%s %s%s%s\n' "$CYAN" "$1" "$RESET" "$BOLD" "$2" "$RESET"; printf '%s────────────────────────────────────────────────────────%s\n' "$DIM" "$RESET"; }
info() { printf '  %s•%s %s\n' "$BLUE" "$RESET" "$*"; }
ok() { printf '  %s✓%s %s\n' "$GREEN" "$RESET" "$*"; }
warn() { printf '  %s!%s %s\n' "$YELLOW" "$RESET" "$*"; }
die() { printf '\n%s✕%s %s\n' "$RED" "$RESET" "$*" >&2; exit 1; }

[[ -n "${PREFIX:-}" && "$PREFIX" == "/data/data/com.termux/files/usr" ]] || die "Este instalador foi feito para Termux no Android."
command -v pkg >/dev/null 2>&1 || die "O comando pkg não foi encontrado."
command -v termux-setup-storage >/dev/null 2>&1 || die "Atualize o pacote termux-tools."
[[ -f "$SCRIPT_DIR/branding/custom.css" && -f "$SCRIPT_DIR/branding/img/logo.svg" && -f "$SCRIPT_DIR/turbnas" ]] || die "Arquivos do projeto ausentes. Execute a partir da pasta TurbNas."
[[ -t 0 ]] || die "Execute o instalador em um terminal interativo."

printf '\n%s╭────────────────────────────────────────────────────────╮\n' "$BLUE"
printf '│                                                        │\n'
printf '│                     %sTurbNas%s                             │\n' "$BOLD" "$RESET$BLUE"
printf '│              Seu espaço pessoal na rede                │\n'
printf '│                                                        │\n'
printf '╰────────────────────────────────────────────────────────╯%s\n' "$RESET"
printf '%sInstalador %s · Android / Termux%s\n' "$DIM" "$VERSION" "$RESET"

step "1/6" "Permissão para acessar os arquivos"
info "O Android solicitará acesso ao armazenamento compartilhado."
termux-setup-storage
printf '\n  Depois de conceder a permissão, pressione ENTER. '
read -r _
[[ -d /storage/emulated/0 && -r /storage/emulated/0 ]] || die "Armazenamento indisponível. Conceda acesso ao Termux nas configurações do Android."
ok "Armazenamento compartilhado disponível."

step "2/6" "Preparando o Termux"
pkg update -y
pkg install -y wget tar python coreutils golang
if ! command -v node >/dev/null 2>&1; then
  pkg install -y nodejs-lts
else
  installed_node_major="$(node -p 'Number(process.versions.node.split(".")[0])')"
  if (( installed_node_major < 24 )); then
    if dpkg-query -W -f='${db:Status-Status}' nodejs-lts 2>/dev/null | grep -qx installed; then
      pkg install -y nodejs-lts
    else
      pkg install -y nodejs
    fi
  fi
fi
pkg install -y npm
for cmd in wget tar python sha256sum go node npm; do command -v "$cmd" >/dev/null 2>&1 || die "Falha ao instalar a dependência $cmd."; done
node_major="$(node -p 'Number(process.versions.node.split(".")[0])')"
(( node_major >= 24 )) || die "O frontend exige Node.js 24 ou superior (instalado: $(node --version))."
npm install --global pnpm@10.33.4
command -v pnpm >/dev/null 2>&1 || die "Não foi possível instalar o pnpm."
[[ "$(pnpm --version)" == "10.33.4" ]] || die "Versão inesperada do pnpm: $(pnpm --version)."
ok "Dependências instaladas (Node.js $(node --version), pnpm $(pnpm --version))."

step "3/6" "Detectando o ambiente Android"
goos="$(go env GOOS)"
goarch="$(go env GOARCH)"
[[ "$goos" == "android" ]] || die "O Go deste ambiente não está configurado para Android (GOOS=$goos)."
case "$goarch" in
  arm64|arm) ;;
  *) die "Arquitetura Android não suportada pelo File Browser: $goarch" ;;
esac
info "Sistema: $goos"
info "Arquitetura: $goarch"
info "O binário será compilado para Android, não para Linux."

step "4/6" "Compilando a interface e o mecanismo de arquivos"
WORK="$(mktemp -d "$PREFIX/tmp/turbnas.XXXXXX")"
mkdir -p "$WORK/bin" "$WORK/source"
info "Baixando o código-fonte do File Browser v$FB_VERSION."
wget -q --show-progress -O "$WORK/filebrowser.tar.gz" "https://github.com/filebrowser/filebrowser/archive/refs/tags/v$FB_VERSION.tar.gz"
tar -xzf "$WORK/filebrowser.tar.gz" -C "$WORK/source" --strip-components=1
[[ -f "$WORK/source/frontend/assets.go" && -f "$WORK/source/frontend/package.json" ]] || die "O código-fonte baixado não contém os arquivos esperados do frontend."
info "Aplicando os módulos próprios do TurbNas à fonte baixada."
python "$SCRIPT_DIR/patches/apply.py" "$WORK/source"
ok "Dashboard, monitoramento e gerenciamento integrados."

info "Instalando as dependências JavaScript (isso pode levar alguns minutos)."
(
  cd "$WORK/source/frontend"
  export CI=1
  export NODE_OPTIONS="--max-old-space-size=1536"
  # Rolldown 1.0.x usado pelo lockfile original pode executar instruções
  # ARMv8.1 indisponíveis em alguns dispositivos Android ARM64 (SIGILL).
  # Vite 8.3.7 resolve Rolldown 1.2.19, que contém a correção para Android ARM64.
  pnpm pkg set 'devDependencies.vite=8.3.7'
  pnpm install --no-frozen-lockfile --network-concurrency=4 --child-concurrency=1
  pnpm run build
)
[[ -s "$WORK/source/frontend/dist/index.html" ]] || die "A compilação do frontend não gerou frontend/dist/index.html."
[[ -n "$(find "$WORK/source/frontend/dist" -type f -print -quit)" ]] || die "A pasta frontend/dist está vazia."
ok "Interface web compilada."

info "Compilando File Browser v$FB_VERSION para Android ($goarch)."
(
  cd "$WORK/source"
  export GOMAXPROCS=2
  export GOFLAGS="-p=2"
  export GOTOOLCHAIN=auto
  go build -trimpath -ldflags="-s -w -X github.com/filebrowser/filebrowser/v2/version.Version=$FB_VERSION" -o "$WORK/bin/filebrowser" .
)
[[ -x "$WORK/bin/filebrowser" ]] || die "A compilação não gerou o executável File Browser."
"$WORK/bin/filebrowser" version >/dev/null 2>&1 || die "O executável compilado não iniciou corretamente no Android."

mkdir -p "$PREFIX/bin" "$APP_HOME" "$BRANDING/img"
if command -v turbnas >/dev/null 2>&1; then turbnas stop >/dev/null 2>&1 || true; fi
install -m 755 "$WORK/bin/filebrowser" "$PREFIX/bin/filebrowser.new"
mv -f "$PREFIX/bin/filebrowser.new" "$PREFIX/bin/filebrowser"
install -m 755 "$SCRIPT_DIR/turbnas" "$PREFIX/bin/turbnas"
install -m 644 "$SCRIPT_DIR/branding/custom.css" "$BRANDING/custom.css"
install -m 644 "$SCRIPT_DIR/branding/img/logo.svg" "$BRANDING/img/logo.svg"
ok "File Browser e frontend incorporado instalados para Android."
step "5/6" "Configurando seu espaço"
[[ -s "$DB" ]] || filebrowser -d "$DB" config init
printf '\n  %sConta de administrador%s\n' "$BOLD" "$RESET"
while true; do
  printf '  Nome de usuário: '
  read -r username
  [[ -n "$username" ]] && break
  warn "O nome de usuário não pode ficar vazio."
done
while true; do
  printf '  Senha (mínimo 12 caracteres): '
  read -r -s password
  printf '\n'
  (( ${#password} >= 12 )) || { warn "Use pelo menos 12 caracteres."; continue; }
  printf '  Confirme a senha: '
  read -r -s confirm
  printf '\n'
  [[ "$password" == "$confirm" ]] && break
  warn "As senhas não coincidem."
done
if filebrowser -d "$DB" users find "$username" >/dev/null 2>&1; then
  filebrowser -d "$DB" users update "$username" --password "$password" --perm.admin --locale pt-br --viewMode mosaic
  ok "Conta existente atualizada."
else
  filebrowser -d "$DB" users add "$username" "$password" --perm.admin --locale pt-br --viewMode mosaic
  ok "Conta administrativa criada."
fi
unset password confirm

while true; do
  printf '  Porta do servidor [8080]: '
  read -r port
  port="${port:-8080}"
  [[ "$port" =~ ^[0-9]{1,5}$ ]] && (( port >= 1024 && port <= 65535 )) || { warn "Escolha uma porta entre 1024 e 65535."; continue; }
  if python - "$port" <<'PY'
import socket, sys
s=socket.socket()
try: s.bind(("0.0.0.0", int(sys.argv[1])))
except OSError: sys.exit(1)
finally: s.close()
PY
  then break; fi
  warn "Essa porta já está em uso."
done
printf '%s\n' "$port" > "$APP_HOME/port"
filebrowser -d "$DB" config set \
  --address "0.0.0.0" --port "$port" --root "/storage/emulated/0" \
  --locale "pt-br" --minimumPasswordLength 12 \
  --branding.name "TurbNas" --branding.color "#0A84FF" \
  --branding.files "$BRANDING" --branding.disableExternal \
  --viewMode "mosaic" --disableExec
ok "Configuração e tema Finder aplicados."

step "6/6" "Iniciando e verificando o servidor"
"$PREFIX/bin/turbnas" start
if ! python - "$port" <<'PY'
import sys, time, urllib.request
url = f"http://127.0.0.1:{sys.argv[1]}/"
for attempt in range(20):
    try:
        with urllib.request.urlopen(url, timeout=3) as response:
            body = response.read(1024).lower()
            if response.status == 200 and b"<html" in body:
                print("  ✓ Interface web respondeu HTTP 200.")
                sys.exit(0)
            raise RuntimeError(f"resposta inesperada: HTTP {response.status}")
    except Exception as exc:
        if attempt == 19:
            print(f"  ✕ Verificação HTTP falhou: {exc}", file=sys.stderr)
            sys.exit(1)
        time.sleep(1)
PY
then
  "$PREFIX/bin/turbnas" stop >/dev/null 2>&1 || true
  tail -n 40 "$APP_HOME/server.log" >&2 || true
  die "O servidor iniciou, mas a interface web não passou na verificação HTTP."
fi
ip="$(python - <<'PY' 2>/dev/null || true
import socket
s=socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
try:
    s.connect(("1.1.1.1", 80))
    print(s.getsockname()[0])
finally:
    s.close()
PY
)"
printf '\n%s╭────────────────────────────────────────────────────────╮\n' "$GREEN"
printf '│                 TURBNAS ESTÁ PRONTO                     │\n'
printf '╰────────────────────────────────────────────────────────╯%s\n' "$RESET"
[[ -n "$ip" ]] && printf '\n  Endereço: %shttp://%s:%s%s\n' "$BOLD" "$ip" "$port" "$RESET" || warn "Consulte o IP Wi-Fi do Android. Porta: $port"
printf '  Usuário: %s\n' "$username"
printf '  Comandos: turbnas status · turbnas stop · turbnas logs\n'
warn "Use somente na rede local. Não encaminhe esta porta para a internet. File Browser está arquivado."
