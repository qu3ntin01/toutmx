# ToutMX — canal `dev`

Version **1.1.0-dev.20261224**. Panel auto-hébergé pour administrer une architecture mail professionnelle.

Ce dépôt ne contient que les versions compilées. Site : https://toutmx.com — documentation : https://docs.toutmx.com

## Installation

```bash
curl -fsSL https://toutmx.com/install | sudo sh -s -- --channel dev
```

Puis ouvrez `https://<serveur>:9543` : l'assistant d'installation démarre.

## Ce qui est validé

La pile **Postfix + Dovecot + Rspamd** est validée de bout en bout sur des installations réelles (amd64) : **Debian 12 et 13, Ubuntu 24.04, AlmaLinux 9** : envoi et réception, alias, signature DKIM, filtres Sieve, sauvegarde, rapports DMARC, portail des boîtes, quarantaine, boîtes partagées, archivage, webmail et agendas (recherche plein texte indisponible sur AlmaLinux).
L'installateur reconnaît aussi Ubuntu 22.04, Rocky Linux 9 et 10, AlmaLinux 10 et l'architecture arm64 : ces cibles sont compilées mais pas encore validées sur une machine réelle.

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
