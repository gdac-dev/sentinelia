# SentinelIA

Détection de deepfakes (images, voix, vidéos) — projet ICT Innovation Week.

L'utilisateur envoie un fichier depuis l'application web ; SentinelIA renvoie un **score de suspicion (0–100 %)**, un **verdict** et une explication en langage simple.

## Architecture

```
 Navigateur
     │
     ▼
 sentinelia-web   (Next.js 16, PWA)        :3000
     │  /api/* relayé (rewrite) vers ↓
     ▼
 sentinelia-api   (Express 5 + TypeScript) :3001 ──► PostgreSQL :5432
     │  envoie le fichier à ↓                          (historique des analyses, signalements)
     ▼
 sentinelia-ai    (FastAPI + Transformers) :8000 ──► API Sightengine (images)
```

| Dossier | Rôle |
|---|---|
| `sentinelia-web/` | Interface : accueil, `/vision` (image/vidéo), `/voix` (audio, enregistrement micro) |
| `sentinelia-api/` | Reçoit les fichiers, appelle le service IA, enregistre les résultats en base |
| `sentinelia-ai/` | Exécute les modèles de détection et calcule le score |

## Modèles d'IA

| Média | Modèle | Rôle |
|---|---|---|
| Image | **Sightengine `genai`** (API externe) | Détection d'image générée par IA — 70 % du score |
| Image | **`dima806/deepfake_vs_real_image_detection`** (local) | Visage manipulé — 30 % du score, seulement si un visage est détecté |
| Image | **OpenCV Haar Cascade** | Détection du visage à analyser |
| Voix | **`garystafford/wav2vec2-deepfake-voice-detector`** (local) | Voix synthétique (moyenne des 2 modèles) |
| Voix | **`MelodyMachine/Deepfake-audio-detection-V2`** (local) | Voix synthétique |
| Vidéo | Mêmes modèles qu'image | Appliqués sur 10 images extraites de la vidéo |

Les modèles locaux (~1,9 Go) sont téléchargés depuis HuggingFace au **premier** lancement, puis mis en cache dans `%USERPROFILE%\.cache\huggingface`.

### Verdicts

| Score | Verdict |
|---|---|
| `< 35` | `authentique` |
| `35 – 55` | `non_concluant` |
| `> 55` | `suspect` |

Le verdict est forcé à `non_concluant` quand les deux modèles sont en fort désaccord.

## Prérequis

- **Node.js** 20+
- **Python 3.12** (pas 3.13/3.14 : `torch 2.7.1` ne les supporte pas)
- **PostgreSQL** (testé avec la version 18)
- **ffmpeg** dans le `PATH` (lecture des fichiers audio, notamment `.webm` enregistrés par le navigateur)
- Un compte **[Sightengine](https://sightengine.com)** (offre gratuite : 2 000 analyses/mois)
- ~4 Go de RAM libre pour le service IA et ~3 Go de disque pour les modèles

## Installation (une seule fois)

```powershell
# 1. Service IA
cd sentinelia-ai
py -3.12 -m venv venv
.\venv\Scripts\python -m pip install -r requirements.txt
copy .env.example .env          # puis renseigner SIGHTENGINE_API_USER / SIGHTENGINE_API_SECRET

# 2. API
cd ..\sentinelia-api
npm install
copy .env.example .env          # puis renseigner DATABASE_URL (mot de passe PostgreSQL)
npm run migrate                 # crée les tables (la base "sentinelia" doit exister)

# 3. Web
cd ..\sentinelia-web
npm install
copy .env.example .env.local    # optionnel : NEXT_PUBLIC_API_URL (défaut http://localhost:3001)
```

Pour créer la base : `CREATE DATABASE sentinelia;` (avec pgAdmin ou `psql -U postgres`).

## Lancement local

Les **3 services** doivent tourner en même temps. PostgreSQL doit aussi être démarré (service Windows `postgresql-x64-18`).

### En une commande (Windows)

```powershell
.\start-local.ps1                # web sur le port 3000
.\start-local.ps1 -WebPort 3002  # si le port 3000 est déjà pris
```

Le script vérifie l'installation puis ouvre une fenêtre par service. Pour arrêter : fermer les fenêtres.

### À la main (3 terminaux)

```powershell
# Terminal 1 — service IA
cd sentinelia-ai
.\venv\Scripts\python -m uvicorn main:app --port 8000

# Terminal 2 — API
cd sentinelia-api
npm run dev

# Terminal 3 — web
cd sentinelia-web
npm run dev
```

Le service IA est prêt quand il affiche **`3/3 modèles locaux prêts`**.

### Adresses

| Adresse | Contenu |
|---|---|
| **http://localhost:3000** | **L'application** (à ouvrir dans le navigateur) |
| http://localhost:3001/api/health | État de l'API |
| http://localhost:8000/health | État du service IA et des modèles chargés |
| http://localhost:8000/docs | Documentation interactive du service IA |

`http://localhost:3001` et `http://localhost:8000` seuls renvoient une erreur « Not Found » : c'est normal, ce sont des services sans page d'accueil.

## Configuration

| Variable | Fichier | Rôle |
|---|---|---|
| `SIGHTENGINE_API_USER`, `SIGHTENGINE_API_SECRET` | `sentinelia-ai/.env` | Clés de l'API Sightengine (obligatoires pour l'analyse d'image) |
| `DATABASE_URL` | `sentinelia-api/.env` | Connexion PostgreSQL |
| `AI_SERVICE_URL` | `sentinelia-api/.env` | Adresse du service IA (défaut `http://localhost:8000`) |
| `PORT` | `sentinelia-api/.env` | Port de l'API (défaut `3001`) |
| `FRONTEND_URL` | `sentinelia-api/.env` | Origine autorisée (CORS) |
| `NEXT_PUBLIC_API_URL` | `sentinelia-web/.env.local` | Adresse de l'API pour le relais `/api/*` |

Les fichiers `.env` ne sont **jamais** commités ; seuls les `.env.example` le sont.

## API

| Méthode | Route | Corps |
|---|---|---|
| `POST` | `/api/analyze/image` | `multipart/form-data`, champ `file` |
| `POST` | `/api/analyze/video` | `multipart/form-data`, champ `file` |
| `POST` | `/api/analyze/voice` | `multipart/form-data`, champ `audio` |
| `POST` | `/api/reports` | JSON `{ description, analysis_id?, source_url?, reporter? }` |
| `GET` | `/api/reports` | 50 derniers signalements |
| `GET` | `/api/health` | État |

Taille maximale d'un fichier : 50 Mo.

## Stockage des fichiers

- **`sentinelia-api/uploads/`** : chaque fichier envoyé y est enregistré et **n'est jamais supprimé automatiquement**. Ce dossier est exclu de git. Pensez à le vider régulièrement : il contient les fichiers des utilisateurs.
- **Service IA** : les fichiers audio/vidéo sont copiés dans un fichier temporaire, supprimé après l'analyse.
- **Base de données** : seuls le nom du fichier, le score, le verdict et les détails sont enregistrés, pas le fichier.
- **`sentinelia-ai/test_samples/`** : images de test pour la calibration (`real/` et `fake/`, exclues de git).

## Tests et calibration

```powershell
cd sentinelia-ai
.\venv\Scripts\python calibration_test.py   # mesure les scores sur test_samples/real et test_samples/fake
.\venv\Scripts\python test_label_mapping.py # vérifie la lecture des étiquettes des modèles
```

Attention : `calibration_test.py` appelle Sightengine pour chaque image (consomme le quota).

## Déploiement

`docker-compose.yml` construit l'API et le service IA (prévu pour un VPS) ; le web est prévu pour Vercel.

```bash
cp .env.vps.example .env      # renseigner les valeurs
docker compose up -d --build
```

Le `docker-compose.yml` ne contient **pas** de service PostgreSQL : `DATABASE_URL` doit pointer vers une base existante (le nom d'hôte `db` de l'exemple suppose qu'un service `db` est ajouté).

## Dépannage

| Problème | Cause / solution |
|---|---|
| `No Python at '...\Python312\python.exe'` | Le `venv` a été créé sur une autre machine. Le recréer, ou corriger le chemin `home` dans `sentinelia-ai/venv/pyvenv.cfg`. |
| `password authentication failed for user "postgres"` | Mot de passe incorrect dans `DATABASE_URL` (`sentinelia-api/.env`). |
| `Port 3000 is in use` | Un autre projet utilise le port : `.\start-local.ps1 -WebPort 3002`. |
| Le service IA s'arrête au démarrage | Mémoire insuffisante : fermer des applications (navigateur…) pour libérer ~4 Go. |
| Premier démarrage du service IA très long | Téléchargement des modèles (~1,9 Go), une seule fois. |
| Erreur 422 « Fichier audio vide, corrompu… » | Le fichier audio est vide ou illisible. |
| « Impossible de contacter le serveur d'analyse » dans l'interface | Vérifier que l'API (3001) et le service IA (8000) tournent. |
