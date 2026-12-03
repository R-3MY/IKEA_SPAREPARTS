# IKEA Spare Parts Monitor

[![CI](https://github.com/R-3MY/IKEA_SPAREPARTS_CHECKER/actions/workflows/ci.yml/badge.svg)](https://github.com/R-3MY/IKEA_SPAREPARTS_CHECKER/actions/workflows/ci.yml)
[![Integration Check](https://github.com/R-3MY/IKEA_SPAREPARTS_CHECKER/actions/workflows/integration.yml/badge.svg)](https://github.com/R-3MY/IKEA_SPAREPARTS_CHECKER/actions/workflows/integration.yml)

Outil léger en Dart (dockérisé en multi-stage sur `scratch`) pour surveiller la disponibilité des pièces détachées IKEA et envoyer une notification Discord avec mention de rôle dès qu'une pièce revient en stock.

## Configuration

1. Dupliquez le fichier d'exemple `.env.example` en `.env` :

```bash
cp .env.example .env
```

2. Renseignez vos variables dans `.env` :

| Variable | Description | Défaut |
| --- | --- | --- |
| `IKEA_PART_IDS` | Liste d'IDs de pièces séparés par des virgules (ex: `10114318,10114315`) | *(requis)* |
| `DISCORD_WEBHOOK_URL` | URL du webhook Discord | *(requis)* |
| `DISCORD_ROLE_ID` | ID du rôle Discord à mentionner quand une pièce est en stock (laisser vide pour désactiver) | — |
| `CHECK_INTERVAL_SECONDS` | Intervalle de vérification en secondes (`0` pour exécuter une seule fois) | `86400` (1 jour) |
| `NOTIFY_ALL` | Mettre à `true` pour notifier même les pièces hors stock (mode debug) | `false` |

## Utilisation avec Docker Compose (recommandé)

```bash
# Build de l'image et lancement en arrière-plan
docker compose up -d --build

# Consulter les logs
docker compose logs -f

# Arrêter le conteneur
docker compose down
```

## Utilisation avec Docker

```bash
# Builder l'image
docker build -t ikea-spareparts .

# Lancer en arrière-plan avec le fichier .env
docker run -d --name ikea-spareparts --restart unless-stopped --env-file .env ikea-spareparts

# Test ponctuel en mode debug (notifie même si hors stock)
docker run --rm --env-file .env ikea-spareparts --once --notify-all
```

## Développement local (Dart)

```bash
dart pub get
dart analyze

# Exécution normale (lit automatiquement .env)
dart run bin/ikea_spareparts.dart

# Test en direct sur une seule passe avec notifications debug
dart run bin/ikea_spareparts.dart --once --notify-all
```

## Tests

```bash
# Tests unitaires (hors ligne)
dart test

# Test d'intégration (appel réel à l'API IKEA)
dart test --run-skipped -t integration
```
