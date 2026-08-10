# Backend — Étape 1 : module Auth

Ce projet contient le squelette NestJS + le module Auth complet (inscription, connexion, refresh token avec rotation, consentement GPS, validation de compte). Les modules Présence, Notifications et Rapports seront ajoutés dans les étapes suivantes selon le même pattern.

Ce code n'a pas été exécuté ni testé automatiquement (environnement de génération sans accès réseau). Suis les étapes ci-dessous pour le faire tourner et le vérifier toi-même.

## 1. Prérequis

- Node.js 20+
- PostgreSQL 15+ avec l'extension PostGIS (voir `schema.sql` livré précédemment)

## 2. Installation

```bash
npm install
cp .env.example .env
# éditer .env : DATABASE_URL et JWT_ACCESS_SECRET au minimum
```

## 3. Base de données

Exécuter le script `schema.sql` (livré à l'étape précédente) sur ta base PostgreSQL avant de démarrer l'API :

```bash
psql "$DATABASE_URL" -f schema.sql
```

## 4. Démarrage

```bash
npm run start:dev
```

L'API démarre sur `http://localhost:3000`.

## 5. Vérification manuelle des endpoints

```bash
# Inscription
curl -X POST http://localhost:3000/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{"nom":"Jean Kouassi","telephone":"+2250700000000","motDePasse":"motdepasse123"}'

# Connexion (échouera tant que le compte n'est pas validé — comportement attendu)
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"identifiant":"+2250700000000","motDePasse":"motdepasse123"}'
```

Pour tester la validation de compte, il faut un premier utilisateur `admin` ou `responsable` déjà `actif` en base — à créer manuellement en base pour ce premier test (un seed automatisé viendra plus tard) :

```sql
UPDATE users SET role = 'admin', statut = 'actif' WHERE telephone = '+2250700000000';
```

## 6. Points à surveiller en relisant le code

- `auth.service.ts` : le refresh token n'est jamais stocké en clair, uniquement son hash bcrypt — la comparaison se fait donc en bouclant sur les tokens actifs de l'utilisateur (`refresh()`, `logout()`). Correct pour un volume d'utilisateurs de l'ordre de quelques centaines ; si l'app grandit beaucoup, envisager de stocker un identifiant de session en clair pour requêter directement.
- `jwt.strategy.ts` : revérifie le statut du compte à chaque requête authentifiée (pas seulement à la connexion), pour qu'une suspension prenne effet immédiatement même sur un token encore valide.
- `app.module.ts` : `synchronize: false` est volontaire — le schéma est piloté par `schema.sql` / migrations, jamais par la synchronisation automatique de TypeORM (dangereux en production).

## 7. Prochaine étape

Une fois ce module vérifié de ton côté, on enchaîne sur le module Présence (geofencing + moteur anti-fraude), qui dépend de celui-ci pour l'authentification et le RBAC déjà en place.

---

# Backend — Étape 2 : module Présence (geofencing + anti-fraude)

Ajouté par-dessus le module Auth. Aucune nouvelle dépendance npm requise — tu peux directement relancer :

```bash
npm run start:dev
```

## Vérification manuelle

Remplace `TOKEN` par l'`accessToken` obtenu via `/api/v1/auth/login`, et connecte-toi avec un compte `admin` actif pour créer une zone.

**1. Créer une zone de geofencing**

```bash
curl -X POST http://localhost:3000/api/v1/zones \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer TOKEN" \
  -d '{"nom":"Église Centrale","latitude":5.3599517,"longitude":-4.0082563,"rayonMetres":100}'
```

Note l'`id` de la zone retournée — il te servira pour l'étape suivante.

**2. Enregistrer un pointage (en tant que serviteur connecté)**

```bash
curl -X POST http://localhost:3000/api/v1/presences \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer TOKEN_SERVITEUR" \
  -d '{
    "clientEventId":"11111111-1111-1111-1111-111111111111",
    "zoneId":"ID_DE_LA_ZONE",
    "latitude":5.3599517,
    "longitude":-4.0082563,
    "horodatageLocal":"2026-08-01T07:00:00.000Z"
  }'
```

Relance exactement la même commande une deuxième fois : tu dois recevoir le **même enregistrement**, pas une erreur ni un doublon — c'est le test de l'idempotence (`clientEventId`).

**3. Tester le déclenchement anti-fraude**

Refais un pointage avec des coordonnées éloignées de la zone (par exemple `latitude: 6.0, longitude: -5.0`) : le champ `statutFraude` de la réponse doit valoir `"suspect"`.

**4. Voir la file de vérification (en tant qu'admin/responsable)**

```bash
curl http://localhost:3000/api/v1/presences/a-verifier -H "Authorization: Bearer TOKEN"
```

## Point d'attention

`retardMinutes` est câblé à `0` pour l'instant (`TODO` dans `presence.service.ts`) : le calcul réel du retard dépend de l'heure d'arrivée prévue par département, qui n'existe pas encore en base (module Organisation, pas encore construit). On le branchera à ce moment-là plutôt que d'écrire un calcul provisoire qu'il faudrait défaire.
