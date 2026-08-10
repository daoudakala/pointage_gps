# Architecture backend — Application de pointage GPS

Document de référence technique pour le développement du backend, basé sur le cahier des charges v3.1. Couvre l'architecture, les entités de données, les endpoints API, la structure de projet et les points de sécurité/conformité à respecter dès l'implémentation.

Fichier compagnon : `schema.sql` (script SQL complet, exécutable tel quel sur PostgreSQL + PostGIS).

---

## 1. Principes d'architecture

- **Monolithe modulaire** (pas de microservices en V1) : un seul déploiement, mais une séparation stricte des responsabilités par module NestJS, pour permettre une extraction future sans réécriture.
- **Chaque module possède ses propres entités et son propre service.** Un module ne doit jamais interroger directement les tables d'un autre module — il passe par le service exposé (`AuthService`, `PresenceService`, etc.).
- **API REST versionnée** (`/api/v1/...`), JSON uniquement.
- **Idempotence obligatoire sur les écritures critiques** (pointages) : le mobile génère un `client_event_id` (UUID) à la création locale de l'événement ; le backend ignore silencieusement tout doublon reçu avec le même identifiant (rejeu réseau, synchronisation différée après coupure).
- **Tout ce qui touche au consentement ou à une correction humaine est journalisé en append-only**, jamais en simple update — exigence directe de la conformité ARTCI (section 17 du cahier des charges).

---

## 2. Les 4 modules

### 2.1 `AuthModule`

Comptes, rôles, tokens, consentement GPS.

**Entités** : `User`, `ConsentGpsLog`, `RefreshToken`

**Endpoints**

| Méthode | Route | Rôle requis | Description |
|---|---|---|---|
| POST | `/api/v1/auth/register` | public | Création de compte, statut initial `en_attente_validation` |
| POST | `/api/v1/auth/login` | public | Retourne access + refresh token |
| POST | `/api/v1/auth/refresh` | authentifié (refresh token) | Rotation du refresh token |
| POST | `/api/v1/auth/logout` | authentifié | Révoque le refresh token courant |
| PATCH | `/api/v1/auth/consent` | serviteur | Accorde ou retire le consentement GPS (écrit une nouvelle ligne `ConsentGpsLog`) |
| PATCH | `/api/v1/users/:id/validate` | admin, responsable | Valide un compte en attente |
| PATCH | `/api/v1/users/:id/role` | admin | Modifie le rôle d'un utilisateur |

### 2.2 `PresenceModule`

Le cœur du système : réception des pointages, geofencing, moteur anti-fraude.

**Entités** : `ZoneGeofence`, `Presence`

**Endpoints**

| Méthode | Route | Rôle requis | Description |
|---|---|---|---|
| POST | `/api/v1/presences` | serviteur | Enregistre un événement de présence (idempotent via `client_event_id`) |
| GET | `/api/v1/presences?user_id&date_debut&date_fin` | tous (scope selon rôle) | Historique des présences |
| PATCH | `/api/v1/presences/:id/valider` | admin, responsable | Traite un pointage marqué `suspect` (valide ou rejette, motif obligatoire) |
| PATCH | `/api/v1/presences/:id/corriger` | admin, responsable | Correction manuelle exceptionnelle (motif obligatoire) |
| GET | `/api/v1/presences/a-verifier` | admin, responsable | File des pointages suspects / en confirmation manuelle |
| GET | `/api/v1/zones` | admin | Liste des zones de geofencing |
| POST | `/api/v1/zones` | admin | Crée une zone (nom, coordonnées, rayon) |
| PATCH | `/api/v1/zones/:id` | admin | Modifie rayon / horaires de surveillance |

### 2.3 `NotificationsModule`

Notifications push, absences, demandes de permission.

**Entités** : `Notification`, `Absence`, `DemandePermission`

**Endpoints**

| Méthode | Route | Rôle requis | Description |
|---|---|---|---|
| GET | `/api/v1/notifications` | authentifié | Liste des notifications de l'utilisateur |
| PATCH | `/api/v1/notifications/:id/lu` | authentifié | Marque comme lue |
| POST | `/api/v1/absences` | serviteur | Déclare une absence |
| PATCH | `/api/v1/absences/:id` | admin, responsable | Accepte / refuse |
| POST | `/api/v1/permissions` | serviteur | Soumet une demande de permission (avec pièce jointe optionnelle) |
| PATCH | `/api/v1/permissions/:id` | admin, responsable | Valide / invalide (commentaire obligatoire si refus) |
| GET | `/api/v1/permissions?statut=en_attente` | admin, responsable | File des demandes en attente |

### 2.4 `RapportsModule`

Statistiques, tableau de bord, exports.

**Endpoints**

| Méthode | Route | Rôle requis | Description |
|---|---|---|---|
| GET | `/api/v1/rapports/dashboard` | admin, responsable | Chiffres clés (présents, absents, retards, taux) |
| GET | `/api/v1/rapports/export?format=xlsx\|pdf\|csv&periode=...` | admin, responsable | Génère et retourne un export |
| GET | `/api/v1/rapports/recherche?nom&departement&date&equipe` | admin, responsable | Recherche multi-critères |

---

## 3. Modèle de données — vue d'ensemble

```
departements 1───n equipes 1───n users
                                 │ 1
                                 │
                                 n
                              presences n───1 zones_geofence
                                 │
users 1───n consent_gps_logs    users 1───n refresh_tokens
users 1───n absences            users 1───n demandes_permission
users 1───n notifications       users 1───n audit_logs
```

Détail complet des colonnes, types, contraintes et index : voir `schema.sql`.

### Résumé des tables

| Table | Rôle |
|---|---|
| `departements` | Département de l'église, heure d'arrivée prévue, tolérance de retard |
| `equipes` | Équipes rattachées à un département |
| `users` | Comptes (admin / responsable / serviteur), statut de validation |
| `consent_gps_logs` | Historique append-only du consentement GPS (exigence légale) |
| `refresh_tokens` | Tokens de rafraîchissement, hashés, avec rotation |
| `zones_geofence` | Zones GPS surveillées (coordonnées, rayon, horaires) |
| `presences` | Chaque pointage, avec indicateurs anti-fraude et mode de validation |
| `absences` | Déclarations d'absence et leur traitement |
| `demandes_permission` | Demandes de permission avant service, avec statut |
| `notifications` | Notifications push envoyées aux utilisateurs |
| `audit_logs` | Journal d'audit (connexions, corrections, changements de rôle) |

---

## 4. Structure de projet NestJS

```
src/
├── main.ts
├── app.module.ts
├── common/
│   ├── guards/            # JwtAuthGuard, RolesGuard
│   ├── decorators/        # @Roles(), @CurrentUser()
│   ├── interceptors/      # logging, audit
│   └── filters/           # exception filters
├── config/
│   └── env.validation.ts
├── modules/
│   ├── auth/
│   │   ├── entities/ (user.entity.ts, consent-gps-log.entity.ts, refresh-token.entity.ts)
│   │   ├── dto/
│   │   ├── auth.controller.ts
│   │   ├── auth.service.ts
│   │   └── auth.module.ts
│   ├── presence/
│   │   ├── entities/ (presence.entity.ts, zone-geofence.entity.ts)
│   │   ├── dto/
│   │   ├── presence.controller.ts
│   │   ├── presence.service.ts
│   │   ├── fraud-detection.service.ts    # mock location, cohérence de déplacement
│   │   └── presence.module.ts
│   ├── notifications/
│   │   ├── entities/ (notification.entity.ts, absence.entity.ts, demande-permission.entity.ts)
│   │   ├── notifications.controller.ts
│   │   ├── notifications.service.ts
│   │   ├── fcm.service.ts
│   │   └── notifications.module.ts
│   └── rapports/
│       ├── rapports.controller.ts
│       ├── rapports.service.ts
│       ├── export.service.ts             # génération xlsx / pdf / csv
│       └── rapports.module.ts
└── database/
    ├── migrations/
    └── seeds/
```

---

## 5. Sécurité et conformité — points à implémenter dès le départ

- **Mots de passe** : bcrypt, coût 12 minimum.
- **Rate limiting** sur `/auth/login` (ex. `@nestjs/throttler`, 5 tentatives / 15 min par IP + par compte).
- **RBAC** : `JwtAuthGuard` + `RolesGuard` sur chaque route protégée, décorateur `@Roles(...)`.
- **Scope responsable** : vérification systématique en service que `equipe_id` de la ressource correspond à celle du responsable connecté (pas uniquement le rôle).
- **Consentement GPS** : jamais un simple booléen mis à jour — toujours une nouvelle ligne dans `consent_gps_logs`, avec version de la politique de confidentialité en vigueur au moment du consentement.
- **Anti-fraude** (`fraud-detection.service.ts`) : à chaque `POST /presences`, vérifier l'indicateur `position_simulee` transmis par le mobile (mock location provider Android / vérifications iOS), la vitesse de déplacement implicite entre deux points GPS successifs de l'utilisateur, et le temps minimum passé dans la zone avant validation définitive.
- **Audit log** : toute connexion, changement de rôle, correction de pointage et changement de statut de consentement écrit une ligne dans `audit_logs` (`user_id`, `action`, `details` en JSONB, `ip`, `created_at`).
- **Aucun export ni partage à des tiers hors du périmètre de l'Église** (cf. section 17.4 du cahier des charges) — les endpoints d'export ne doivent jamais accepter de destinataire externe en paramètre.

---

## 6. Variables d'environnement à prévoir

```
DATABASE_URL=postgresql://user:password@host:5432/pointage_gps
JWT_ACCESS_SECRET=
JWT_ACCESS_EXPIRES=15m
JWT_REFRESH_SECRET=
JWT_REFRESH_EXPIRES=30d
FCM_SERVER_KEY=
STORAGE_BUCKET_URL=
STORAGE_BUCKET_KEY=
RATE_LIMIT_LOGIN_MAX=5
RATE_LIMIT_LOGIN_WINDOW_MIN=15
GEOFENCE_DEFAULT_RADIUS_M=100
```

---

## 7. Ce qui reste hors de ce document

- Le détail du flux de synchronisation offline côté mobile (file d'attente locale → `POST /presences`) — voir échange précédent sur l'architecture frontend.
- La configuration CI/CD et le Dockerfile de déploiement.
- Les migrations de données et jeux de données de test (`seeds/`), à écrire une fois le schéma validé avec le client.
