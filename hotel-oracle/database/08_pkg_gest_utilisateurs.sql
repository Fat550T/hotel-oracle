-- ======================================================================
-- CAS D'UTILISATION : GESTION DES UTILISATEURS  (VERSION 2)
-- Package PKG_GEST_UTILISATEURS
--
-- Chaque utilisateur existe maintenant a DEUX endroits :
--   1) une ligne dans la table UTILISATEUR (authentification de l'application)
--   2) un vrai compte Oracle (CREATE USER) associe a un role ROLE_xxx
--
-- Ordre d'execution : 01_system_droits.sql (SYSTEM) -> 04_roles.sql
--                     -> 05_pkg_messages.sql -> CE FICHIER -> 09_init_comptes.sql
--
-- ATTENTION : CREATE/ALTER/DROP USER sont des ordres DDL : Oracle fait un COMMIT
-- implicite. Les procedures ajouter / supprimer / modifier / mots de passe valident
-- donc le travail en cours de la session.
-- ======================================================================

-- ----------------------------------------------------------------------
-- Specification
-- ----------------------------------------------------------------------
CREATE OR REPLACE PACKAGE PKG_GEST_UTILISATEURS AS

    c_longueur_min_mdp CONSTANT NUMBER := 8;

    -- Hash du mot de passe (MD5 sale par l'identifiant du compte)
    FUNCTION hacher (p_idutilisateur IN NUMBER, p_mdp IN VARCHAR2) RETURN VARCHAR2;

    -- Le compte Oracle existe-t-il ? (recherche dans ALL_USERS)
    FUNCTION compte_oracle_existe (p_login IN VARCHAR2) RETURN BOOLEAN;

    -- ===== Gestion des vrais comptes Oracle =====
    PROCEDURE creer_compte_oracle     (p_login IN VARCHAR2, p_mdp IN VARCHAR2, p_role IN VARCHAR2);
    PROCEDURE changer_mdp_oracle      (p_login IN VARCHAR2, p_mdp IN VARCHAR2);
    PROCEDURE changer_role_oracle     (p_login IN VARCHAR2, p_ancien_role IN VARCHAR2, p_nouveau_role IN VARCHAR2);
    PROCEDURE supprimer_compte_oracle (p_login IN VARCHAR2);

    -- AJOUTER : cree la ligne UTILISATEUR ET le compte Oracle (role = poste de l'employe)
    PROCEDURE ajouter (p_idemploye IN NUMBER, p_login IN VARCHAR2, p_mdp IN VARCHAR2,
                       p_role IN VARCHAR2 DEFAULT NULL, p_id OUT NUMBER);

    -- MODIFIER : login (impossible si compte Oracle) et/ou role (les valeurs NULL sont inchangees)
    PROCEDURE modifier (p_id IN NUMBER, p_login IN VARCHAR2 DEFAULT NULL, p_role IN VARCHAR2 DEFAULT NULL);

    -- Changement du mot de passe par l'utilisateur (ancien mot de passe exige)
    PROCEDURE changer_mot_de_passe (p_id IN NUMBER, p_ancien IN VARCHAR2, p_nouveau IN VARCHAR2);

    -- Reinitialisation par l'administrateur
    PROCEDURE reinitialiser_mot_de_passe (p_id IN NUMBER, p_nouveau IN VARCHAR2);

    -- SUPPRIMER : supprime le compte Oracle ET la ligne (refuse le dernier administrateur)
    PROCEDURE supprimer (p_id IN NUMBER);

    -- RECHERCHER : par login, role et/ou nom (criteres facultatifs, combinables)
    FUNCTION rechercher (p_login IN VARCHAR2 DEFAULT NULL, p_role IN VARCHAR2 DEFAULT NULL,
                         p_nom IN VARCHAR2 DEFAULT NULL) RETURN SYS_REFCURSOR;

    -- AUTHENTIFICATION de l'application : retourne l'identifiant du compte, ou leve une erreur
    FUNCTION authentifier (p_login IN VARCHAR2, p_mdp IN VARCHAR2) RETURN NUMBER;

    -- Initialisation : pour chaque ligne de UTILISATEUR, mot de passe = <login>@2026
    -- (hash + compte Oracle cree ou mis a jour). A lancer une fois apres le chargement des donnees.
    PROCEDURE initialiser_comptes_existants;

END PKG_GEST_UTILISATEURS;
/

-- ----------------------------------------------------------------------
-- Corps
-- ----------------------------------------------------------------------
CREATE OR REPLACE PACKAGE BODY PKG_GEST_UTILISATEURS AS

    -- ===== Outils prives =====

    -- Login : minuscules, 4 a 20 caracteres, sans espace
    FUNCTION normaliser_login (p_login IN VARCHAR2) RETURN VARCHAR2 IS
        v VARCHAR2(100) := LOWER(TRIM(p_login));
    BEGIN
        IF v IS NULL OR NOT REGEXP_LIKE(v, '^[a-z0-9._-]{4,20}$') THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_login_invalide);
        END IF;
        RETURN v;
    END normaliser_login;

    -- Regle du mot de passe : longueur minimale, pas de guillemet (il est place entre guillemets dans le DDL)
    PROCEDURE verifier_mdp (p_mdp IN VARCHAR2) IS
    BEGIN
        IF p_mdp IS NULL OR LENGTH(p_mdp) < c_longueur_min_mdp THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_mdp_trop_court, c_longueur_min_mdp);
        END IF;
        IF INSTR(p_mdp, '"') > 0 THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_mdp_invalide);
        END IF;
    END verifier_mdp;

    -- Un autre compte (table) utilise-t-il deja ce login ?
    FUNCTION login_existe (p_login IN VARCHAR2, p_exclure_id IN NUMBER DEFAULT NULL) RETURN BOOLEAN IS
        v_nb NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_nb FROM UTILISATEUR
        WHERE Login = p_login
          AND (p_exclure_id IS NULL OR IdUTILISATEUR <> p_exclure_id);
        RETURN v_nb > 0;
    END login_existe;

    -- Nombre d'administrateurs (pour ne jamais supprimer le dernier)
    FUNCTION nb_admins RETURN NUMBER IS
        v_nb NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_nb FROM UTILISATEUR WHERE ROLE = 'ADMINISTRATEUR';
        RETURN v_nb;
    END nb_admins;

    -- Nom du role Oracle associe a un role de l'application
    FUNCTION nom_role_oracle (p_role IN VARCHAR2) RETURN VARCHAR2 IS
        v VARCHAR2(40);
    BEGIN
        v := CASE UPPER(TRIM(p_role))
                 WHEN 'ADMINISTRATEUR'  THEN 'ROLE_ADMINISTRATEUR'
                 WHEN 'RECEPTIONNISTE'  THEN 'ROLE_RECEPTIONNISTE'
                 WHEN 'CHEF PERSONNEL'  THEN 'ROLE_CHEF_PERSONNEL'
                 WHEN 'FEMME DE CHAMBRE' THEN 'ROLE_FEMME_DE_CHAMBRE'
                 ELSE NULL
             END;
        IF v IS NULL THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_role_invalide, p_role);
        END IF;
        RETURN v;
    END nom_role_oracle;

    -- Role fourni (NULL accepte) : doit etre l'un des 4 roles du sujet
    FUNCTION valider_role (p_role IN VARCHAR2) RETURN VARCHAR2 IS
        v      VARCHAR2(30) := UPPER(TRIM(p_role));
        v_test VARCHAR2(40);
    BEGIN
        IF v IS NOT NULL THEN
            v_test := nom_role_oracle(v);   -- leve c_role_invalide si le role est inconnu
        END IF;
        RETURN v;
    END valider_role;

    -- Traduit une erreur Oracle (DDL) en message de l'application. Leve toujours une erreur.
    PROCEDURE traduire_erreur (p_code IN NUMBER, p_msg IN VARCHAR2, p_login IN VARCHAR2) IS
    BEGIN
        IF    p_code = -1920 THEN PKG_MESSAGES.raise_error(PKG_MESSAGES.c_compte_oracle_existe, UPPER(p_login));
        ELSIF p_code = -1940 THEN PKG_MESSAGES.raise_error(PKG_MESSAGES.c_compte_connecte, UPPER(p_login));
        ELSIF p_code = -1031 THEN PKG_MESSAGES.raise_error(PKG_MESSAGES.c_droits_insuffisants);
        ELSE PKG_MESSAGES.raise_error(PKG_MESSAGES.c_compte_oracle_erreur, UPPER(p_login), SUBSTR(p_msg, 1, 200));
        END IF;
    END traduire_erreur;

    -- ===== Hachage =====
    FUNCTION hacher (p_idutilisateur IN NUMBER, p_mdp IN VARCHAR2) RETURN VARCHAR2 IS
    BEGIN
        -- MD5 sale par l'identifiant du compte (choix assume pour le projet).
        -- Variante plus robuste (necessite GRANT EXECUTE ON DBMS_CRYPTO) :
        --   RETURN RAWTOHEX(DBMS_CRYPTO.HASH(UTL_RAW.CAST_TO_RAW('HOTEL#2026#' || p_idutilisateur || '#' || p_mdp),
        --                                    DBMS_CRYPTO.HASH_SH256));
        RETURN RAWTOHEX(DBMS_OBFUSCATION_TOOLKIT.MD5(
                   input => UTL_RAW.CAST_TO_RAW('HOTEL#2026#' || p_idutilisateur || '#' || p_mdp)));
    END hacher;

    -- ===== Comptes Oracle reels =====
    FUNCTION compte_oracle_existe (p_login IN VARCHAR2) RETURN BOOLEAN IS
        v_nb NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_nb FROM ALL_USERS WHERE USERNAME = UPPER(TRIM(p_login));
        RETURN v_nb > 0;
    END compte_oracle_existe;

    PROCEDURE creer_compte_oracle (p_login IN VARCHAR2, p_mdp IN VARCHAR2, p_role IN VARCHAR2) IS
        v_user   VARCHAR2(130);
        v_role_o VARCHAR2(40);
        v_cree   BOOLEAN := FALSE;
        v_code   NUMBER;
        v_msg    VARCHAR2(1000);
    BEGIN
        v_user   := DBMS_ASSERT.ENQUOTE_NAME(UPPER(normaliser_login(p_login)));
        v_role_o := nom_role_oracle(p_role);
        verifier_mdp(p_mdp);
        BEGIN
            EXECUTE IMMEDIATE 'CREATE USER ' || v_user || ' IDENTIFIED BY "' || p_mdp || '"';
            v_cree := TRUE;
            EXECUTE IMMEDIATE 'GRANT ' || v_role_o || ' TO ' || v_user;
        EXCEPTION
            WHEN OTHERS THEN
                v_code := SQLCODE;
                v_msg  := SQLERRM;
                IF v_cree THEN   -- on ne laisse pas un compte a moitie cree
                    BEGIN
                        EXECUTE IMMEDIATE 'DROP USER ' || v_user;
                    EXCEPTION WHEN OTHERS THEN NULL;
                    END;
                END IF;
                traduire_erreur(v_code, v_msg, p_login);
        END;
    END creer_compte_oracle;

    PROCEDURE changer_mdp_oracle (p_login IN VARCHAR2, p_mdp IN VARCHAR2) IS
        v_code NUMBER;
        v_msg  VARCHAR2(1000);
    BEGIN
        verifier_mdp(p_mdp);
        IF compte_oracle_existe(p_login) THEN   -- sans compte Oracle : rien a faire
            BEGIN
                EXECUTE IMMEDIATE 'ALTER USER ' || DBMS_ASSERT.ENQUOTE_NAME(UPPER(TRIM(p_login)))
                                  || ' IDENTIFIED BY "' || p_mdp || '"';
            EXCEPTION
                WHEN OTHERS THEN
                    v_code := SQLCODE;
                    v_msg  := SQLERRM;
                    traduire_erreur(v_code, v_msg, p_login);
            END;
        END IF;
    END changer_mdp_oracle;

    PROCEDURE changer_role_oracle (p_login IN VARCHAR2, p_ancien_role IN VARCHAR2, p_nouveau_role IN VARCHAR2) IS
        v_user  VARCHAR2(130);
        v_old   VARCHAR2(40);
        v_new   VARCHAR2(40);
        v_code  NUMBER;
        v_msg   VARCHAR2(1000);
    BEGIN
        v_old := nom_role_oracle(p_ancien_role);
        v_new := nom_role_oracle(p_nouveau_role);
        IF v_old <> v_new AND compte_oracle_existe(p_login) THEN
            v_user := DBMS_ASSERT.ENQUOTE_NAME(UPPER(TRIM(p_login)));
            BEGIN
                BEGIN
                    EXECUTE IMMEDIATE 'REVOKE ' || v_old || ' FROM ' || v_user;
                EXCEPTION
                    WHEN OTHERS THEN
                        IF SQLCODE <> -1951 THEN RAISE; END IF;   -- -1951 : role non accorde, sans importance
                END;
                EXECUTE IMMEDIATE 'GRANT ' || v_new || ' TO ' || v_user;
            EXCEPTION
                WHEN OTHERS THEN
                    v_code := SQLCODE;
                    v_msg  := SQLERRM;
                    traduire_erreur(v_code, v_msg, p_login);
            END;
        END IF;
    END changer_role_oracle;

    PROCEDURE supprimer_compte_oracle (p_login IN VARCHAR2) IS
        v_code NUMBER;
        v_msg  VARCHAR2(1000);
    BEGIN
        IF compte_oracle_existe(p_login) THEN
            BEGIN
                EXECUTE IMMEDIATE 'DROP USER ' || DBMS_ASSERT.ENQUOTE_NAME(UPPER(TRIM(p_login))) || ' CASCADE';
            EXCEPTION
                WHEN OTHERS THEN
                    v_code := SQLCODE;
                    v_msg  := SQLERRM;
                    traduire_erreur(v_code, v_msg, p_login);
            END;
        END IF;
    END supprimer_compte_oracle;

    -- ===== AJOUTER =====
    PROCEDURE ajouter (p_idemploye IN NUMBER, p_login IN VARCHAR2, p_mdp IN VARCHAR2,
                       p_role IN VARCHAR2 DEFAULT NULL, p_id OUT NUMBER) IS
        v_login  UTILISATEUR.Login%TYPE;
        v_poste  EMPLOYE.POSTE%TYPE;
        v_statut EMPLOYE.STATUT%TYPE;
        v_role   UTILISATEUR.ROLE%TYPE;
        v_nb     NUMBER;
        v_id     NUMBER;
    BEGIN
        v_login := normaliser_login(p_login);
        verifier_mdp(p_mdp);

        -- l'employe doit exister et etre actif
        BEGIN
            SELECT POSTE, STATUT INTO v_poste, v_statut FROM EMPLOYE WHERE IdEMPLOYE = p_idemploye;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_employe_inexistant, p_idemploye);
        END;
        IF v_statut <> 'ACTIF' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_employe_inactif, p_idemploye);
        END IF;

        -- role : celui du poste ; un autre role n'est pas accepte (pas d'elevation de privileges)
        v_role := NVL(valider_role(p_role), v_poste);
        IF v_role <> v_poste THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_role_incoherent, v_role, v_poste);
        END IF;

        -- un seul compte par employe, un login unique
        SELECT COUNT(*) INTO v_nb FROM UTILISATEUR WHERE IdEMPLOYE = p_idemploye;
        IF v_nb > 0 THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_employe_a_compte, p_idemploye);
        END IF;
        IF login_existe(v_login) THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_login_utilise, v_login);
        END IF;

        -- l'identifiant est obtenu avant l'insertion car il sale le hash
        SELECT seq_utilisateur.NEXTVAL INTO v_id FROM DUAL;

        -- 1) le vrai compte Oracle (DDL : commit implicite). Echoue si le nom est deja pris par Oracle (ex. SYSTEM)
        creer_compte_oracle(v_login, p_mdp, v_role);

        -- 2) la ligne de la table ; en cas d'echec on supprime le compte pour rester coherent
        BEGIN
            INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE)
            VALUES (v_id, p_idemploye, v_login, hacher(v_id, p_mdp), v_role);
        EXCEPTION
            WHEN DUP_VAL_ON_INDEX THEN
                supprimer_compte_oracle(v_login);
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_login_utilise, v_login);
            WHEN OTHERS THEN
                supprimer_compte_oracle(v_login);
                RAISE;
        END;

        p_id := v_id;
    END ajouter;

    -- ===== MODIFIER =====
    PROCEDURE modifier (p_id IN NUMBER, p_login IN VARCHAR2 DEFAULT NULL, p_role IN VARCHAR2 DEFAULT NULL) IS
        v_login_ancien UTILISATEUR.Login%TYPE;
        v_role_ancien  UTILISATEUR.ROLE%TYPE;
        v_poste        EMPLOYE.POSTE%TYPE;
        v_login        UTILISATEUR.Login%TYPE;
        v_role         UTILISATEUR.ROLE%TYPE;
    BEGIN
        BEGIN
            SELECT u.Login, u.ROLE, e.POSTE INTO v_login_ancien, v_role_ancien, v_poste
            FROM UTILISATEUR u JOIN EMPLOYE e ON e.IdEMPLOYE = u.IdEMPLOYE
            WHERE u.IdUTILISATEUR = p_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_utilisateur_introuvable, p_id);
        END;

        -- login
        IF p_login IS NULL THEN
            v_login := v_login_ancien;
        ELSE
            v_login := normaliser_login(p_login);
            IF v_login <> v_login_ancien THEN
                -- Oracle ne sait pas renommer un utilisateur
                IF compte_oracle_existe(v_login_ancien) THEN
                    PKG_MESSAGES.raise_error(PKG_MESSAGES.c_login_non_modifiable, v_login_ancien);
                END IF;
                IF login_existe(v_login, p_id) THEN
                    PKG_MESSAGES.raise_error(PKG_MESSAGES.c_login_utilise, v_login);
                END IF;
            END IF;
        END IF;

        -- role
        IF p_role IS NULL THEN
            v_role := v_role_ancien;
        ELSE
            v_role := valider_role(p_role);
            IF v_role <> v_poste THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_role_incoherent, v_role, v_poste);
            END IF;
        END IF;

        -- on ne retire pas le role d'administrateur au dernier administrateur
        IF v_role_ancien = 'ADMINISTRATEUR' AND v_role <> 'ADMINISTRATEUR' AND nb_admins <= 1 THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_dernier_admin);
        END IF;

        -- 1) le role Oracle (DDL), 2) la ligne de la table
        IF v_role <> v_role_ancien THEN
            changer_role_oracle(v_login_ancien, v_role_ancien, v_role);
        END IF;
        UPDATE UTILISATEUR SET Login = v_login, ROLE = v_role WHERE IdUTILISATEUR = p_id;
    EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_login_utilise, v_login);
    END modifier;

    -- ===== MOTS DE PASSE =====
    PROCEDURE changer_mot_de_passe (p_id IN NUMBER, p_ancien IN VARCHAR2, p_nouveau IN VARCHAR2) IS
        v_hash  UTILISATEUR.MOT_DE_PASSE%TYPE;
        v_login UTILISATEUR.Login%TYPE;
    BEGIN
        BEGIN
            SELECT MOT_DE_PASSE, Login INTO v_hash, v_login FROM UTILISATEUR WHERE IdUTILISATEUR = p_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_utilisateur_introuvable, p_id);
        END;

        IF v_hash <> hacher(p_id, p_ancien) THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_ancien_mdp_incorrect);
        END IF;

        verifier_mdp(p_nouveau);
        changer_mdp_oracle(v_login, p_nouveau);   -- DDL d'abord
        UPDATE UTILISATEUR SET MOT_DE_PASSE = hacher(p_id, p_nouveau) WHERE IdUTILISATEUR = p_id;
    END changer_mot_de_passe;

    PROCEDURE reinitialiser_mot_de_passe (p_id IN NUMBER, p_nouveau IN VARCHAR2) IS
        v_login UTILISATEUR.Login%TYPE;
    BEGIN
        BEGIN
            SELECT Login INTO v_login FROM UTILISATEUR WHERE IdUTILISATEUR = p_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_utilisateur_introuvable, p_id);
        END;

        verifier_mdp(p_nouveau);
        changer_mdp_oracle(v_login, p_nouveau);
        UPDATE UTILISATEUR SET MOT_DE_PASSE = hacher(p_id, p_nouveau) WHERE IdUTILISATEUR = p_id;
    END reinitialiser_mot_de_passe;

    -- ===== SUPPRIMER =====
    PROCEDURE supprimer (p_id IN NUMBER) IS
        v_role  UTILISATEUR.ROLE%TYPE;
        v_login UTILISATEUR.Login%TYPE;
    BEGIN
        BEGIN
            SELECT ROLE, Login INTO v_role, v_login FROM UTILISATEUR WHERE IdUTILISATEUR = p_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_utilisateur_introuvable, p_id);
        END;

        IF v_role = 'ADMINISTRATEUR' AND nb_admins <= 1 THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_dernier_admin);
        END IF;

        supprimer_compte_oracle(v_login);   -- DDL d'abord (echoue si le compte est connecte)
        DELETE FROM UTILISATEUR WHERE IdUTILISATEUR = p_id;
    END supprimer;

    -- ===== RECHERCHER (le hash du mot de passe n'est jamais retourne) =====
    FUNCTION rechercher (p_login IN VARCHAR2 DEFAULT NULL, p_role IN VARCHAR2 DEFAULT NULL,
                         p_nom IN VARCHAR2 DEFAULT NULL) RETURN SYS_REFCURSOR IS
        v_cur SYS_REFCURSOR;
    BEGIN
        OPEN v_cur FOR
            SELECT u.IdUTILISATEUR, u.Login, u.ROLE,
                   e.IdEMPLOYE, e.NomEmp, e.PrenomEmp, e.STATUT AS STATUT_EMPLOYE,
                   CASE WHEN EXISTS (SELECT 1 FROM ALL_USERS a WHERE a.USERNAME = UPPER(u.Login))
                        THEN 'O' ELSE 'N' END AS COMPTE_ORACLE
            FROM UTILISATEUR u
            JOIN EMPLOYE e ON e.IdEMPLOYE = u.IdEMPLOYE
            WHERE (p_login IS NULL OR u.Login LIKE '%' || LOWER(TRIM(p_login)) || '%')
              AND (p_role  IS NULL OR u.ROLE = UPPER(TRIM(p_role)))
              AND (p_nom   IS NULL OR UPPER(e.NomEmp)    LIKE '%' || UPPER(TRIM(p_nom)) || '%'
                                   OR UPPER(e.PrenomEmp) LIKE '%' || UPPER(TRIM(p_nom)) || '%')
            ORDER BY u.Login;
        RETURN v_cur;
    END rechercher;

    -- ===== AUTHENTIFICATION (application) =====
    FUNCTION authentifier (p_login IN VARCHAR2, p_mdp IN VARCHAR2) RETURN NUMBER IS
        v_id     UTILISATEUR.IdUTILISATEUR%TYPE;
        v_hash   UTILISATEUR.MOT_DE_PASSE%TYPE;
        v_statut EMPLOYE.STATUT%TYPE;
        v_idemp  EMPLOYE.IdEMPLOYE%TYPE;
    BEGIN
        BEGIN
            SELECT u.IdUTILISATEUR, u.MOT_DE_PASSE, e.STATUT, e.IdEMPLOYE
            INTO v_id, v_hash, v_statut, v_idemp
            FROM UTILISATEUR u JOIN EMPLOYE e ON e.IdEMPLOYE = u.IdEMPLOYE
            WHERE u.Login = LOWER(TRIM(p_login));
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                -- meme message qu'un mauvais mot de passe : on ne revele pas si le login existe
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_identifiants_incorrects);
        END;

        IF p_mdp IS NULL OR v_hash <> hacher(v_id, p_mdp) THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_identifiants_incorrects);
        END IF;

        IF v_statut <> 'ACTIF' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_employe_inactif, v_idemp);
        END IF;

        RETURN v_id;
    END authentifier;

    -- ===== INITIALISATION des comptes existants =====
    PROCEDURE initialiser_comptes_existants IS
        v_mdp VARCHAR2(100);
    BEGIN
        FOR r IN (SELECT IdUTILISATEUR, Login, ROLE FROM UTILISATEUR ORDER BY IdUTILISATEUR) LOOP
            v_mdp := r.Login || '@2026';
            UPDATE UTILISATEUR SET MOT_DE_PASSE = hacher(r.IdUTILISATEUR, v_mdp)
            WHERE IdUTILISATEUR = r.IdUTILISATEUR;
            IF compte_oracle_existe(r.Login) THEN
                changer_mdp_oracle(r.Login, v_mdp);
            ELSE
                creer_compte_oracle(r.Login, v_mdp, r.ROLE);
            END IF;
        END LOOP;
        COMMIT;
    END initialiser_comptes_existants;

END PKG_GEST_UTILISATEURS;
/
SHOW ERRORS PACKAGE BODY PKG_GEST_UTILISATEURS
