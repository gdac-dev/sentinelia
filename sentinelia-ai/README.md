# SentinelIA — Service d'analyse IA

Service FastAPI de détection de deepfakes pour SentinelIA.

## Modèles utilisés

| Route | Modèles | Combinaison |
|---|---|---|
| `/analyze/image` | Sightengine `genai` (API) + `dima806/deepfake_vs_real_image_detection` (visage, via OpenCV Haar Cascade) | 70 % / 30 % (dima806 seulement si un visage est détecté) |
| `/analyze/voice` | `garystafford/wav2vec2-deepfake-voice-detector` + `MelodyMachine/Deepfake-audio-detection-V2` | Moyenne |
| `/analyze/video` | Modèles image appliqués sur 10 frames | Moyenne des frames |

Voir le [README principal](../README.md) pour l'architecture et le lancement complet.

## Installation

Python **3.12** requis (`torch 2.7.1` ne supporte pas 3.13+), ainsi que `ffmpeg` dans le `PATH`.

```bash
# Créer un environnement virtuel
py -3.12 -m venv venv
venv\Scripts\activate      # Windows
# source venv/bin/activate  # Linux/Mac

# Installer les dépendances
pip install -r requirements.txt
```

## Lancement

```bash
python -m uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Le premier lancement télécharge les modèles (~1,9 Go). Le service est prêt quand il affiche `3/3 modèles locaux prêts`.

Le service sera accessible sur `http://localhost:8000`.  
Documentation interactive : `http://localhost:8000/docs`

## Format de réponse

Toutes les routes retournent le même format JSON :

```json
{
  "score": 73.45,
  "verdict": "suspect",
  "label": "Signes de manipulation détectés",
  "explanation": "Notre analyse détecte des signatures...",
  "details": {
    "desaccord": 4.2,
    "nb_modeles_utilises": 2,
    "modeles": { "...": { "score": 71.0 } }
  }
}
```

## Codes d'erreur

| Code | Cas |
|---|---|
| `400` | Image invalide ou corrompue |
| `422` | Fichier audio vide, corrompu ou dans un format non supporté |
| `503` | Aucun modèle disponible pour ce type de média |

## Verdicts

| Score | Verdict | Signification |
|---|---|---|
| `< 35` | `authentique` | Contenu probablement authentique |
| `35 – 55` | `non_concluant` | Analyse ambiguë, vérification recommandée |
| `> 55` | `suspect` | Signes de manipulation par IA détectés |

Le verdict passe à `non_concluant` quand les modèles sont en fort désaccord.
