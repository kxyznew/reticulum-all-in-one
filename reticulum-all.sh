#!/usr/bin/env bash
set -Eeuo pipefail

APP_NAME="Reticulum All-in-One"
RNS_HOST="rns1.buildwithparallel.com"
RNS_PORT="4242"

RNS_CONFIG_DIR="${HOME}/.reticulum"
RNS_CONFIG="${RNS_CONFIG_DIR}/config"
RNS_LOG_DIR="${RNS_CONFIG_DIR}/log"
RNS_BACKUP_DIR="${RNS_CONFIG_DIR}/backups"

GREEN='\033[0;32m'; CYAN='\033[0;36m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; RESET='\033[0m'; BOLD='\033[1m'
msg(){ echo -e "${CYAN}[RNS]${RESET} $*"; }
ok(){ echo -e "${GREEN}[ OK ]${RESET} $*"; }
warn(){ echo -e "${YELLOW}[ !! ]${RESET} $*"; }
err(){ echo -e "${RED}[ERR ]${RESET} $*"; }
pause(){ echo; read -r -p "Press Enter to continue..."; }
command_exists(){ command -v "$1" >/dev/null 2>&1; }
rns_bin(){ echo "${HOME}/.reticulum-venv/bin/$1"; }

banner(){
  clear
  echo -e "${CYAN}${BOLD}"
  cat <<'EOF'
██████╗ ███╗   ██╗███████╗
██╔══██╗████╗  ██║██╔════╝
██████╔╝██╔██╗ ██║███████╗
██╔══██╗██║╚██╗██║╚════██║
██║  ██║██║ ╚████║███████║
╚═╝  ╚═╝╚═╝  ╚═══╝╚══════╝
       RETICULUM ALL-IN-ONE
EOF
  echo -e "${RESET}"
  echo "Parallel TCP Client"
  echo "Host : ${RNS_HOST}"
  echo "Port : ${RNS_PORT}"
  echo "Config: ${RNS_CONFIG}"
  echo
}

install_dependencies(){
  command_exists apt-get || { err "Ubuntu/Debian apt-get is required."; return 1; }
  sudo apt-get update
  sudo apt-get install -y python3 python3-pip python3-venv python3-dev build-essential curl git netcat-openbsd ca-certificates
  ok "System dependencies installed."
}

setup_python(){
  local VENV="${HOME}/.reticulum-venv"
  [[ -d "$VENV" ]] || python3 -m venv "$VENV"
  # shellcheck disable=SC1091
  source "${VENV}/bin/activate"
  python -m pip install --upgrade pip
  python -m pip install --upgrade rns
  deactivate || true
  ok "Reticulum installed/updated."
}

backup_config(){
  mkdir -p "$RNS_BACKUP_DIR"
  if [[ -f "$RNS_CONFIG" ]]; then
    local stamp
    stamp="$(date '+%Y%m%d-%H%M%S')"
    cp "$RNS_CONFIG" "${RNS_BACKUP_DIR}/config-${stamp}"
    ok "Configuration backed up."
  fi
}

create_config(){
  mkdir -p "$RNS_CONFIG_DIR" "$RNS_LOG_DIR" "$RNS_BACKUP_DIR"
  backup_config
  cat > "$RNS_CONFIG" <<EOF
[reticulum]

enable_transport = Yes
respond_to_probes = Yes

[logging]

loglevel = 4

[interfaces]

[[Parallel Public TCP]]

type = TCPClientInterface
enabled = Yes
target_host = ${RNS_HOST}
target_port = ${RNS_PORT}
EOF
  chmod 600 "$RNS_CONFIG"
  ok "Configuration created: $RNS_CONFIG"
}

test_tcp(){
  msg "Testing TCP connectivity..."
  if command_exists nc; then
    if nc -z -w 5 "$RNS_HOST" "$RNS_PORT" 2>/dev/null; then
      ok "TCP connection to ${RNS_HOST}:${RNS_PORT} is reachable."
    else
      warn "TCP connection to ${RNS_HOST}:${RNS_PORT} failed."
    fi
  else
    warn "netcat unavailable; skipping test."
  fi
}

start_rns(){
  local RNSD
  RNSD="$(rns_bin rnsd)"
  [[ -x "$RNSD" ]] || { err "rnsd not found. Install Reticulum first."; return 1; }

  if [[ -f "${RNS_CONFIG_DIR}/rnsd.pid" ]]; then
    local oldpid
    oldpid="$(cat "${RNS_CONFIG_DIR}/rnsd.pid" 2>/dev/null || true)"
    if [[ -n "$oldpid" ]] && kill -0 "$oldpid" 2>/dev/null; then
      ok "Reticulum daemon is already running (PID $oldpid)."
      return
    fi
  fi

  mkdir -p "$RNS_CONFIG_DIR" "$RNS_LOG_DIR"
  msg "Starting Reticulum daemon..."
  nohup "$RNSD" > "${RNS_LOG_DIR}/rnsd.log" 2>&1 &
  echo $! > "${RNS_CONFIG_DIR}/rnsd.pid"
  sleep 3

  if kill -0 "$(cat "${RNS_CONFIG_DIR}/rnsd.pid")" 2>/dev/null; then
    ok "Reticulum daemon started."
  else
    err "Reticulum daemon failed to start."
    tail -n 30 "${RNS_LOG_DIR}/rnsd.log" 2>/dev/null || true
  fi
}

stop_rns(){
  [[ -f "${RNS_CONFIG_DIR}/rnsd.pid" ]] || { warn "No PID file found."; return; }
  local pid
  pid="$(cat "${RNS_CONFIG_DIR}/rnsd.pid")"
  if kill -0 "$pid" 2>/dev/null; then
    kill "$pid"
    ok "Reticulum stopped."
  else
    warn "Reticulum is not running."
  fi
  rm -f "${RNS_CONFIG_DIR}/rnsd.pid"
}

status_rns(){
  local RNSTATUS
  RNSTATUS="$(rns_bin rnstatus)"
  [[ -x "$RNSTATUS" ]] && "$RNSTATUS" || err "rnstatus unavailable."
}

interface_status(){
  [[ -f "$RNS_CONFIG" ]] || { err "Configuration does not exist."; return; }
  grep -A8 -B2 "Parallel Public TCP" "$RNS_CONFIG"
}

path_menu(){
  local RNPATH
  RNPATH="$(rns_bin rnpath)"
  [[ -x "$RNPATH" ]] || { err "rnpath unavailable."; return; }
  read -r -p "Destination hash (optional): " DEST
  [[ -n "$DEST" ]] && "$RNPATH" "$DEST" || "$RNPATH"
}

probe_node(){
  local RNPROBE
  RNPROBE="$(rns_bin rnprobe)"
  [[ -x "$RNPROBE" ]] || { err "rnprobe unavailable."; return; }
  read -r -p "Destination hash: " DEST
  [[ -n "$DEST" ]] || { warn "No destination supplied."; return; }
  "$RNPROBE" "$DEST"
}

view_logs(){
  local LOG="${RNS_LOG_DIR}/rnsd.log"
  [[ -f "$LOG" ]] && tail -n 100 "$LOG" || warn "No Reticulum log exists yet."
}

open_resources(){
  local URLS=("https://rmap.world/" "https://columba.network/" "https://ratspeak.org/" "https://buildwithparallel.com/")
  printf '%s\n' "${URLS[@]}"
  if command_exists xdg-open; then
    read -r -p "Open these resources? [y/N]: " ANSWER
    [[ "$ANSWER" =~ ^[Yy]$ ]] && for URL in "${URLS[@]}"; do xdg-open "$URL" >/dev/null 2>&1 & done
  fi
}

full_install(){
  install_dependencies || return 1
  setup_python
  create_config
  test_tcp
  read -r -p "Start Reticulum now? [Y/n]: " ANSWER
  [[ "$ANSWER" =~ ^[Nn]$ ]] || start_rns
  pause
}

menu(){
  while true; do
    banner
    echo "  1) Full install + configure"
    echo "  2) Install/update Reticulum"
    echo "  3) Create/rebuild configuration"
    echo "  4) Test public TCP node"
    echo "  5) Start Reticulum"
    echo "  6) Stop Reticulum"
    echo "  7) Reticulum status"
    echo "  8) Interface configuration"
    echo "  9) Find/query path"
    echo " 10) Probe destination"
    echo " 11) View Reticulum logs"
    echo " 12) Backup configuration"
    echo " 13) Open Reticulum resources"
    echo "  0) Exit"
    echo
    read -r -p "Select: " CHOICE
    case "$CHOICE" in
      1) full_install ;;
      2) install_dependencies; setup_python; pause ;;
      3) create_config; pause ;;
      4) test_tcp; pause ;;
      5) start_rns; pause ;;
      6) stop_rns; pause ;;
      7) status_rns; pause ;;
      8) interface_status; pause ;;
      9) path_menu; pause ;;
      10) probe_node; pause ;;
      11) view_logs; pause ;;
      12) backup_config; pause ;;
      13) open_resources; pause ;;
      0) stop_rns || true; exit 0 ;;
      *) warn "Invalid selection."; sleep 1 ;;
    esac
  done
}

menu
