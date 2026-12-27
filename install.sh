#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
IFS=$'\n\t'
VERSION="0.2.0"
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
pkg install -y wget tar python coreutils
for cmd in wget tar python sha256sum; do command -v "$cmd" >/dev/null 2>&1 || die "Falha ao instalar a dependência $cmd."; done
ok "Dependências instaladas."

step "3/6" "Detectando o dispositivo"
arch="$(uname -m)"
case "$arch" in
  aarch64) asset="linux-arm64-filebrowser.tar.gz"; sha="c55b3450b6ac07ef73b5b49f0b2955a8e755100b71af1df73f9e5d25b12fd27a" ;;
  x86_64) asset="linux-amd64-filebrowser.tar.gz"; sha="b14db2bb8033caa3f80205eb6578b2ed0744ebd9e716b790bc4a9703ce909e88" ;;
  i386|i486|i586|i686|x86) asset="linux-386-filebrowser.tar.gz"; sha="3c9202ef93e7176f82e67aff4859a82344f44527b95079b8c4df931e95306340" ;;
  armv7l|armv7*) asset="linux-armv7-filebrowser.tar.gz"; sha="dee508c90f30434cb7cce0cac5359dece2e938792bbcaff03cbccb7f8e37bd8c" ;;
  armv6l|armv6*) asset="linux-armv6-filebrowser.tar.gz"; sha="2c43e09c0688e9eee76cce0482cc6f0c72f33ff455b38e80f9fc1c2df9b7ba36" ;;
  armv5*|arm) asset="linux-armv5-filebrowser.tar.gz"; sha="ba9b4121fb9961645135c815b953eb94061628762b9f532e3f6743acaa62c685" ;;
  *) die "Arquitetura não suportada: $arch" ;;
esac
info "Arquitetura: $arch"
info "Pacote: $asset"

step "4/6" "Instalando o mecanismo de arquivos"
WORK="$(mktemp -d "$PREFIX/tmp/turbnas.XXXXXX")"
archive="$WORK/$asset"
info "Baixando File Browser v$FB_VERSION."
wget --show-progress -O "$archive" "$RELEASE/$asset"
printf '%s  %s\n' "$sha" "$archive" | sha256sum -c - >/dev/null || die "SHA-256 inválido. Download cancelado."
tar -xzf "$archive" -C "$WORK" filebrowser
[[ -x "$WORK/filebrowser" ]] || die "Executável ausente no pacote."
mkdir -p "$PREFIX/bin" "$APP_HOME" "$BRANDING/img"
if command -v turbnas >/dev/null 2>&1; then turbnas stop >/dev/null 2>&1 || true; fi
install -m 755 "$WORK/filebrowser" "$PREFIX/bin/filebrowser.new"
mv -f "$PREFIX/bin/filebrowser.new" "$PREFIX/bin/filebrowser"
install -m 755 "$SCRIPT_DIR/turbnas" "$PREFIX/bin/turbnas"
install -m 644 "$SCRIPT_DIR/branding/custom.css" "$BRANDING/custom.css"
install -m 644 "$SCRIPT_DIR/branding/img/logo.svg" "$BRANDING/img/logo.svg"
ok "File Browser verificado e instalado."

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

step "6/6" "Iniciando o servidor"
"$PREFIX/bin/turbnas" start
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
