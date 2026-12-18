# ToutMX — canal `dev`

Version **1.0.0-dev.20261218**. Panel auto-hébergé pour administrer une architecture mail professionnelle.

Ce dépôt ne contient que les versions compilées. Site : https://toutmx.com — documentation : https://docs.toutmx.com

## Installation

```bash
curl -fsSL https://toutmx.com/install | sudo sh -s -- --channel dev
```

Puis ouvrez `https://<serveur>:9543` : l'assistant d'installation démarre.

## Ce qui est validé

La pile **Postfix + Dovecot + Rspamd** sur **Debian 12 (amd64)** est validée de bout en bout sur une installation réelle : envoi et réception, alias, signature DKIM, filtres Sieve, sauvegarde, rapports DMARC.
L'installateur reconnaît aussi Debian 13, Ubuntu 22.04 et 24.04, AlmaLinux et Rocky Linux 9 et 10, ainsi que l'architecture arm64 : ces cibles sont compilées mais ne sont pas encore validées sur une machine réelle.

## Fichiers

| Fichier | Rôle |
|---|---|
| `toutmx-linux-amd64.tar.gz`, `toutmx-linux-arm64.tar.gz` | Binaires `toutmx` et `toutmx-engine`, service systemd, exemple de configuration |
| `SHA256SUMS` | Sommes de contrôle, vérifiées par le script d'installation |
| `manifest.json` | Version, date et empreintes de ce canal |
| `install.sh` | Script d'installation |

Vérification manuelle : `sha256sum -c SHA256SUMS`.

## Signature

Cette version n'est pas signée : `manifest.json` indique `"signed": false` et le script d'installation ne vérifie que les sommes SHA-256. Quand une version est signée, `SHA256SUMS.sig` (Ed25519) et `release-key.pub` sont publiés ici et le script vérifie la signature avant d'installer.
