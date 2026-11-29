#!/bin/sh
# Installation de ToutMX.
#   curl -fsSL https://toutmx.com/install | sudo sh
#   curl -fsSL https://toutmx.com/install | sudo sh -s -- --channel dev
#   … | sudo sh -s -- --waf                       derrière ToutWAF, sur la même machine
#   … | sudo sh -s -- --waf --listen 10.0.0.5:9543 --trusted-proxies 10.0.0.2
set -eu

# Clé publique de signature des versions (Ed25519, PEM), inscrite à la construction.
# Vide : cette archive n'est pas signée, seules les sommes SHA-256 sont vérifiées.
RELEASE_PUBKEY=""

CHANNEL=stable
BASES="${TOUTMX_DOWNLOAD_BASE:-}"
LISTEN=""
WAF=0
PROXIES=""
REQUIRE_SIG=0
while [ $# -gt 0 ]; do
  case "$1" in
    --channel) CHANNEL="$2"; shift 2 ;;
    --base) BASES="$2"; shift 2 ;;
    --listen) LISTEN="$2"; shift 2 ;;
    --waf) WAF=1; shift ;;
    --trusted-proxies) PROXIES="$2"; shift 2 ;;
    --require-signature) REQUIRE_SIG=1; shift ;;
    -h|--help)
      echo "usage : install.sh [--channel stable|dev] [--base URL] [--listen ADRESSE:PORT]"
      echo "                   [--waf] [--trusted-proxies LISTE] [--require-signature]"
      echo "  --waf                 la console n'écoute plus sur toutes les interfaces : 127.0.0.1:9543 par défaut,"
      echo "                        ou l'adresse privée donnée par --listen ; ToutWAF la publie et la filtre"
      echo "  --trusted-proxies     adresses ou plages dont l'en-tête X-Forwarded-For est cru (défaut avec --waf en local : 127.0.0.0/8,::1)"
      echo "  --require-signature   refuse d'installer une archive non signée ou dont la signature ne se vérifie pas"
      exit 0 ;;
    *) echo "option inconnue : $1" >&2; exit 2 ;;
  esac
done
if [ "$WAF" -eq 1 ] && [ -z "$LISTEN" ]; then LISTEN="127.0.0.1:9543"; fi
case "$CHANNEL" in stable|dev) ;; *) echo "canal inconnu : $CHANNEL" >&2; exit 2 ;; esac
# Dépôt principal, puis dépôt de secours.
[ -n "$BASES" ] || BASES="https://repo.qu3ntin.com/toutmx/toutmx/-/raw/$CHANNEL https://raw.githubusercontent.com/qu3ntin01/toutmx/$CHANNEL"

[ "$(id -u)" -eq 0 ] || { echo "Ce script doit être lancé en root (sudo)." >&2; exit 1; }
[ "$(uname -s)" = Linux ] || { echo "ToutMX s'installe sur Linux." >&2; exit 1; }
case "$(uname -m)" in
  x86_64|amd64) ARCH=amd64 ;;
  aarch64|arm64) ARCH=arm64 ;;
  *) echo "architecture non prise en charge : $(uname -m)" >&2; exit 1 ;;
esac
command -v curl >/dev/null || { echo "curl est requis." >&2; exit 1; }
command -v sha256sum >/dev/null || { echo "sha256sum est requis." >&2; exit 1; }
command -v systemctl >/dev/null || { echo "systemd est requis." >&2; exit 1; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
FILE="toutmx-linux-$ARCH.tar.gz"
OK=0
for BASE in $BASES; do
  echo "Téléchargement depuis $BASE"
  if curl -fsSL "$BASE/$FILE" -o "$TMP/$FILE" && curl -fsSL "$BASE/SHA256SUMS" -o "$TMP/SHA256SUMS"; then OK=1; break; fi
done
[ "$OK" -eq 1 ] || { echo "Téléchargement impossible." >&2; exit 1; }
# Signature Ed25519 du fichier des sommes, quand la version est signée.
verify_signature() {
  [ -n "$RELEASE_PUBKEY" ] || return 2
  command -v openssl >/dev/null || return 3
  curl -fsSL "$BASE/SHA256SUMS.sig" -o "$TMP/SHA256SUMS.sig.b64" || return 4
  printf '%s\n' "$RELEASE_PUBKEY" > "$TMP/release.pub"
  (base64 -d "$TMP/SHA256SUMS.sig.b64" > "$TMP/SHA256SUMS.sig") 2>/dev/null || return 4
  openssl pkeyutl -verify -pubin -inkey "$TMP/release.pub" -rawin -in "$TMP/SHA256SUMS" -sigfile "$TMP/SHA256SUMS.sig" >/dev/null 2>&1 \
    || openssl pkeyutl -verify -pubin -inkey "$TMP/release.pub" -in "$TMP/SHA256SUMS" -sigfile "$TMP/SHA256SUMS.sig" >/dev/null 2>&1 \
    || return 1
}
SIG=0; verify_signature || SIG=$?
case "$SIG" in
  0) echo "Signature de la version vérifiée." ;;
  1) echo "Signature invalide : installation interrompue." >&2; exit 1 ;;
  4) echo "Signature introuvable alors que cette version doit être signée : installation interrompue." >&2; exit 1 ;;
  *) if [ "$REQUIRE_SIG" -eq 1 ]; then echo "Signature non vérifiable (archive non signée ou openssl absent) : installation interrompue." >&2; exit 1; fi
     echo "Attention : signature non vérifiée (archive non signée ou openssl absent). Seules les sommes SHA-256 sont contrôlées." >&2 ;;
esac
(cd "$TMP" && grep " $FILE\$" SHA256SUMS | sha256sum -c - >/dev/null) || { echo "Somme de contrôle invalide : installation interrompue." >&2; exit 1; }
tar -C "$TMP" -xzf "$TMP/$FILE"

install -d -m 0755 /etc/toutmx
install -d -m 0750 /var/lib/toutmx
systemctl stop toutmx 2>/dev/null || true
install -m 0755 "$TMP/toutmx/toutmx" /usr/local/bin/toutmx
install -m 0755 "$TMP/toutmx/toutmx-engine" /usr/local/bin/toutmx-engine
[ -f /etc/toutmx/toutmx.env ] || install -m 0640 "$TMP/toutmx/toutmx.env.example" /etc/toutmx/toutmx.env
# Écrit ou remplace une variable dans /etc/toutmx/toutmx.env.
set_env() {
  F=/etc/toutmx/toutmx.env
  grep -v "^#\{0,1\}$1=" "$F" > "$F.tmp" 2>/dev/null || true
  printf '%s=%s\n' "$1" "$2" >> "$F.tmp"
  cat "$F.tmp" > "$F"; rm -f "$F.tmp"
}
if [ -n "$LISTEN" ]; then set_env TOUTMX_LISTEN "$LISTEN"; fi
if [ "$WAF" -eq 1 ]; then
  case "$LISTEN" in
    127.*|localhost:*|\[::1\]:*)
      # Même machine que ToutWAF : le trafic ne quitte pas l'hôte, TLS est terminé par ToutWAF.
      set_env TOUTMX_TLS off
      [ -n "$PROXIES" ] || PROXIES="127.0.0.0/8,::1" ;;
    *)
      # Autre machine : la console reste en HTTPS sur son adresse privée.
      [ -n "$PROXIES" ] || echo "Attention : indiquez l'adresse de ToutWAF avec --trusted-proxies pour que la console voie l'adresse réelle des clients." >&2 ;;
  esac
fi
if [ -n "$PROXIES" ]; then set_env TOUTMX_TRUSTED_PROXIES "$PROXIES"; fi
install -m 0644 "$TMP/toutmx/toutmx.service" /etc/systemd/system/toutmx.service
systemctl daemon-reload
systemctl enable --now toutmx

VERSION="$(cat "$TMP/toutmx/VERSION")"
ADDR="$(hostname -I 2>/dev/null | awk '{print $1}')"; [ -n "$ADDR" ] || ADDR="$(hostname)"
echo
echo "ToutMX $VERSION est installé."
if [ "$WAF" -eq 1 ]; then
  echo "La console écoute sur $LISTEN, sans exposition directe : publiez-la depuis ToutWAF,"
  echo "puis ouvrez l'adresse publique pour lancer l'assistant d'installation."
elif [ -n "$LISTEN" ]; then
  echo "La console écoute sur $LISTEN."
else
  echo "Ouvrez https://$ADDR:9543 pour lancer l'assistant d'installation."
  echo "Le certificat du panel est auto-signé : votre navigateur demandera une confirmation."
  echo "La console tourne en root : ne la laissez pas exposée à Internet sans filtrage (pare-feu, ToutWAF ou VPN)."
fi
