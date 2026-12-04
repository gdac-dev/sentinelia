# SentinelIA — Web

Interface Next.js 16 (PWA) de SentinelIA : accueil, `/vision` (image et vidéo) et `/voix` (audio, avec enregistrement au micro).

Les appels `/api/*` sont relayés vers l'API Express (`NEXT_PUBLIC_API_URL`, défaut `http://localhost:3001`) par une règle `rewrites` dans `next.config.ts`.

```bash
npm install
npm run dev            # http://localhost:3000  (ou: npx next dev -p 3002)
npm run build          # build de production (webpack, requis par next-pwa)
```

Voir le [README principal](../README.md) pour l'architecture, la configuration et le lancement des 3 services.
