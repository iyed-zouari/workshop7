# Workshop 7: Configuration Supabase - Authentification et RBAC

Ce document explique comment configurer Supabase pour le Workshop 7 avec authentification et contrôle d'accès basé sur les rôles (RBAC).

## Étape 1: Activer l'authentification dans Supabase

1. Allez dans votre **Supabase Dashboard** → **Authentication** → **Providers**
2. Activez **Email/Password**
3. Pour le développement, vous pouvez désactiver :
   - Confirmation d'email
   - Authentification par téléphone
   - Fournisseurs tiers (Google, GitHub, etc.)

⚠️ **Note de sécurité** : En production, réactivez toujours la confirmation d'email et imposez des mots de passe forts via **Authentication** → **Settings**.

## Étape 2: Créer la table `profiles`

La table `auth.users` stocke les identifiants, mais les données spécifiques à l'application (comme le rôle et l'assignation de salle) appartiennent à une table séparée et liée.

1. Allez dans **Table Editor** → **New Table**
2. Créez la table `profiles` avec les colonnes suivantes :

| Colonne | Type | Contraintes | Notes |
|---------|------|-------------|-------|
| `id` | uuid | Primary Key, Foreign Key → `auth.users.id` | Lie à Supabase Auth |
| `username` | text | Not Null, Unique | Identifiant lisible par l'humain |
| `role` | text | Not Null, Default: 'client' | Un parmi: 'client', 'agent', 'admin' |
| `waiting_room_id` | uuid | Nullable, FK → `waiting_rooms.id` | Utilisé uniquement par les agents/admins |

**Pourquoi une table séparée ?**
- Garde `auth.users` propre et sécurisé
- Permet des champs personnalisés sans toucher au schéma interne de Supabase
- Permet des politiques RLS basées sur `profiles.role`

## Étape 3: Exécuter les scripts SQL

### Option A: Script complet (recommandé)

Exécutez le script `sql/setup_profiles.sql` dans l'éditeur SQL de Supabase. Ce script :
- Crée la table `profiles`
- Active RLS sur `profiles`
- Crée les politiques RLS pour `profiles`
- Crée la fonction `handle_new_user()`
- Crée le trigger `on_auth_user_created`
- Met à jour les politiques RLS pour `clients` et `waiting_rooms`

### Option B: Scripts séparés

1. Exécutez d'abord `sql/setup_profiles.sql` pour créer la table et le trigger
2. Ensuite, exécutez `sql/setup_rls_policies.sql` pour les politiques RLS

## Étape 4: Tester la création automatique de profil

1. Inscrivez-vous via l'application Flutter ou l'interface d'authentification Supabase
2. Vérifiez qu'une ligne `profiles` est créée automatiquement :
   ```sql
   SELECT * FROM profiles WHERE id = '<user_id>';
   ```

## Étape 5: Créer des utilisateurs de test avec différents rôles

Pour tester les différents rôles, vous pouvez mettre à jour manuellement les profils :

```sql
-- Créer un admin (remplacez 'user-id' par l'ID réel)
UPDATE profiles SET role = 'admin' WHERE id = 'user-id';

-- Créer un agent assigné à une salle (remplacez les IDs)
UPDATE profiles 
SET role = 'agent', waiting_room_id = 'room-id' 
WHERE id = 'user-id';

-- Les clients gardent le rôle par défaut 'client'
```

## Politiques RLS (Row Level Security)

### Table `profiles`
- **Lecture** : Les utilisateurs peuvent lire leur propre profil
- **Mise à jour** : Les utilisateurs peuvent mettre à jour leur propre profil (sauf `role` et `waiting_room_id`)
- **Admins** : Accès complet à tous les profils

### Table `clients`
- **Lecture** : Tous les utilisateurs authentifiés
- **Insertion** : Les clients peuvent s'ajouter eux-mêmes à la file
- **Mise à jour/Suppression** : 
  - Agents : Seulement pour leur salle assignée
  - Admins : Pour toutes les salles

### Table `waiting_rooms`
- **Lecture** : Tous les utilisateurs authentifiés
- **Écriture** : Seulement les admins
- **Agents** : Peuvent lire leur salle assignée

## Test de session persistante

1. Connectez-vous à l'application
2. Fermez complètement l'application (tuez-la depuis les applications récentes)
3. Rouvrez l'application → Vous devriez être automatiquement connecté et dirigé vers l'écran approprié selon votre rôle

## Dépannage

### Le profil n'est pas créé automatiquement
- Vérifiez que le trigger `on_auth_user_created` existe :
  ```sql
  SELECT * FROM pg_trigger WHERE tgname = 'on_auth_user_created';
  ```
- Vérifiez les logs Supabase pour les erreurs

### Erreurs de permissions RLS
- Assurez-vous que RLS est activé sur toutes les tables
- Vérifiez que les politiques sont correctement créées
- Testez avec un utilisateur authentifié dans l'éditeur SQL :
  ```sql
  SET LOCAL role authenticated;
  SET LOCAL request.jwt.claims = '{"sub": "user-id"}';
  SELECT * FROM profiles WHERE id = 'user-id';
  ```

### L'utilisateur ne peut pas se connecter
- Vérifiez que l'authentification Email/Password est activée
- Vérifiez que l'email n'est pas déjà utilisé
- Vérifiez les logs d'authentification dans Supabase Dashboard

## Prochaines étapes

Une fois la configuration terminée :
1. Testez l'inscription et la connexion dans l'application
2. Créez des utilisateurs avec différents rôles
3. Testez les permissions pour chaque rôle
4. Vérifiez que les politiques RLS fonctionnent correctement

## Ressources

- [Documentation Supabase Auth](https://supabase.com/docs/guides/auth)
- [Documentation RLS](https://supabase.com/docs/guides/auth/row-level-security)
- [Flutter Supabase Package](https://pub.dev/packages/supabase_flutter)

