#!/bin/bash
set -e

: "${CUPS_ADMIN_PASSWORD:?CUPS_ADMIN_PASSWORD is required}"
ADMIN_USER="${CUPS_ADMIN_USER:-cupsadmin}"
PRINTER_NAME="${PRINTER_NAME:-Brother_HL2310D}"
PRINTER_URI="${PRINTER_URI:-socket://192.168.1.18:9100}"

if [ "${#CUPS_ADMIN_PASSWORD}" -lt 12 ]; then
  echo "CUPS_ADMIN_PASSWORD must contain at least 12 characters." >&2
  exit 1
fi

if ! id "$ADMIN_USER" >/dev/null 2>&1; then
  useradd -M -s /usr/sbin/nologin -G lpadmin "$ADMIN_USER"
fi
printf '%s:%s\n' "$ADMIN_USER" "$CUPS_ADMIN_PASSWORD" | chpasswd
unset CUPS_ADMIN_PASSWORD

mkdir -p /run/cups /var/log/cups /var/spool/cups
cupsd -f &
CUPSD_PID=$!
trap 'kill "$CUPSD_PID" 2>/dev/null || true; wait "$CUPSD_PID" 2>/dev/null || true' EXIT
trap 'exit 0' TERM INT

ready=false
for i in $(seq 1 30); do
  if lpstat -r >/dev/null 2>&1; then
    ready=true
    break
  fi
  if ! kill -0 "$CUPSD_PID" 2>/dev/null; then
    break
  fi
  sleep 1
done
if [ "$ready" != true ]; then
  echo "CUPS did not start." >&2
  exit 1
fi

if ! lpstat -p "$PRINTER_NAME" >/dev/null 2>&1; then
  PRINTER_MODEL="${PRINTER_MODEL:-$(lpinfo -m | awk 'tolower($0) ~ /brother hl-l2300d/ && tolower($0) ~ /brlaser/ {print $1; exit}')}"
  if [ -z "$PRINTER_MODEL" ]; then
    echo "Brother HL-L2300D brlaser driver not found; set PRINTER_MODEL explicitly." >&2
    exit 1
  fi
  lpadmin -p "$PRINTER_NAME" -E -v "$PRINTER_URI" -m "$PRINTER_MODEL" \
    -o printer-is-shared=true -o PageSize=A4 -L "Synology"
  lpadmin -d "$PRINTER_NAME"
fi

wait "$CUPSD_PID"
