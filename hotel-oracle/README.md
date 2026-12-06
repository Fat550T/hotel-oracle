# Gestion des réservations dans un hôtel — Oracle / PL/SQL + interface Java

Projet SGBD (2ING INFO, ENIT, 2026-2027) : base de données Oracle d'un hôtel avec règles d'intégrité,
packages PL/SQL, gestion des privilèges par rôles, audit, et une interface Java Swing.

## Contenu

| Dossier | Rôle |
|---|---|
| `database/` | Scripts SQL / PL/SQL, à exécuter **dans l'ordre des numéros** |
| `database/tests/` | Scripts de test (les lignes marquées `ATTENDU` sont des refus normaux = test réussi) |
| `hotel-interface/` | Application de bureau Java Swing (JDBC Oracle) |

**Trois cas d'utilisation** : gestion du nettoyage, gestion des réservations, gestion des utilisateurs et des privilèges.
La logique métier est dans la base (triggers + packages `PKG_GEST_*`) ; l'interface Java ne fait qu'appeler les packages.

## Prérequis

- Oracle Database XE (testé avec les scripts prévus pour 11g XE ; sur 18c/21c, se connecter à `XEPDB1`)
- SQL Developer
- Un utilisateur Oracle `HOTEL` (propriétaire du schéma) déjà créé, avec `CREATE SESSION`, `CREATE TABLE`, `CREATE VIEW`, `CREATE PROCEDURE`, `CREATE TRIGGER`, `CREATE SEQUENCE`, `CREATE JOB`
- Pour l'interface : JDK 11+ et Maven (ou le driver `ojdbc11.jar` dans `hotel-interface/lib/`)

## Installation de la base

Chaque script s'exécute avec **F5 (Run Script)** dans SQL Developer.

| # | Script | Connecté en | Description |
|---|---|---|---|
| 01 | `01_system_droits.sql` | **SYSTEM** | Droits nécessaires à `HOTEL` (comptes, rôles, trigger de connexion). Une seule fois. |
| 02 | `02_tables.sql` | HOTEL | Tables, séquences, triggers de règles, index |
| 03 | `03_donnees.sql` | HOTEL | Jeux de données fictifs (dates relatives à `SYSDATE`) |
| 04 | `04_roles.sql` | HOTEL | Les 4 rôles : administrateur, réceptionniste, chef du personnel, femme de chambre |
| 05 | `05_pkg_messages.sql` | HOTEL | Package central des messages d'erreur / notifications |
| 06 | `06_triggers_messages.sql` | HOTEL | Triggers recréés avec `PKG_MESSAGES` |
| 07 | `07_table_notification.sql` | HOTEL | Table des notifications clients |
| 08 | `08_pkg_gest_utilisateurs.sql` | HOTEL | Gestion des utilisateurs (ligne `UTILISATEUR` + vrai compte Oracle) |
| 09 | `09_init_comptes.sql` | HOTEL | Crée un compte Oracle par utilisateur existant |
| 10 | `10_pkg_gest_nettoyage.sql` | HOTEL | Gestion du nettoyage |
| 11 | `11_pkg_gest_reservations.sql` | HOTEL | Gestion des réservations |
| 12 | `12_commentaires_colonnes.sql` | HOTEL | Commentaires sur `MONTANT_Reserv` et `PAYE` |
| 13 | `13_vues_et_droits.sql` | HOTEL | Vues en lecture seule + droits par rôle |
| 14 | `14_droits_reservations.sql` | HOTEL | `EXECUTE` sur le package réservations |
| 15 | `15_tables_journaux.sql` | HOTEL | Tables d'audit (LDD, connexions) — **voir remarque ci-dessous** |
| 16 | `16_triggers_ldd_connexions.sql` | HOTEL | Audit des commandes LDD, protection des tables, journal des connexions |
| 17 | `17_job_quotidien.sql` | HOTEL | Job quotidien (14 h) : termine les séjours, annule les réservations non payées |

> **Remarque sur `15_tables_journaux.sql`** : le script d'origine a été perdu ; ce fichier a été **reconstitué**
> à partir de l'usage qu'en font les triggers et les tests. Il n'a pas été exécuté sur une base Oracle avant
> publication. Si tu trouves une erreur, c'est ici qu'il faut regarder en premier.

**Réinstallation complète** : le trigger `trg_ddl_protection` refuse le `DROP TABLE` des tables de l'application.
Faire d'abord `ALTER TRIGGER trg_ddl_protection DISABLE;`, puis `ENABLE` à la fin.

## Comptes de démonstration

L'étape 09 crée un compte Oracle par ligne de la table `UTILISATEUR`, avec le mot de passe **`<login>@2026`**.
Ce sont des **mots de passe de démonstration** : à ne jamais utiliser tels quels hors d'un environnement de test.

Comptes utilisés dans `tests/02_test_privileges.sql` : `smejri` (femme de chambre), `abensalah` (réceptionniste),
`njlassi` (chef du personnel), `mgharbi` (administrateur). Le compte `lbouzid` correspond à un employé inactif
(sa connexion est refusée par le trigger de connexion).

Les mots de passe applicatifs sont stockés hachés (MD5 salé par l'identifiant, `DBMS_OBFUSCATION_TOOLKIT`) : un choix
assumé pour rester compatible avec Oracle 11g, qui ne propose pas SHA-256 dans ce package. Ce n'est pas adapté à
un usage en production.

## Tests

Dans l'ordre, une fois l'installation terminée :

1. `tests/01_test_nettoyage.sql` (en HOTEL, tout est annulé par `ROLLBACK`)
2. `tests/02_test_privileges.sql` (chaque bloc avec la connexion de l'utilisateur concerné)
3. `tests/03_test_reservations.sql` (en HOTEL, tout est annulé par `ROLLBACK`)
4. `tests/04_test_audit_job.sql` (en HOTEL ; les tests LDD laissent des lignes dans `AUDIT_LDD`, c'est normal)

## Interface Java

```bash
cd hotel-interface

# Avec Maven (le driver ojdbc11 est téléchargé automatiquement)
mvn compile exec:java -Dexec.mainClass=hotel.Main

# Sans Maven : placer ojdbc11.jar dans lib/ puis
./lancer.sh        # Linux / macOS
lancer.bat         # Windows
```

À l'écran de connexion : saisir le **compte Oracle** de l'utilisateur (ex. `njlassi`), son mot de passe, l'URL JDBC
(par défaut `jdbc:oracle:thin:@localhost:1521:XE` ; pour XE 18c/21c utiliser
`jdbc:oracle:thin:@//localhost:1521/XEPDB1`) et le schéma des packages (`HOTEL`). Les écrans affichés dépendent du rôle Oracle.

## Structure du dépôt

```
.
├── database/
│   ├── 01_system_droits.sql … 17_job_quotidien.sql
│   └── tests/
├── hotel-interface/
│   ├── pom.xml, lancer.sh, lancer.bat
│   ├── lib/
│   └── src/main/{java/hotel, resources/hotel}
├── .gitignore
└── README.md
```
