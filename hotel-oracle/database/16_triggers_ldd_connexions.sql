-- ======================================================================
-- 3) Triggers sur les evenements LDD et sur les instances utilisateurs (connexions)
-- Prerequis : 01_system_droits.sql, 15_tables_journaux.sql, 05_pkg_messages.sql
-- ======================================================================

-- LDD (1/2) : journal de toutes les commandes CREATE / ALTER / DROP / GRANT... du schema
CREATE OR REPLACE TRIGGER trg_ddl_audit
AFTER DDL ON SCHEMA
BEGIN
    prc_audit_ldd(ORA_SYSEVENT, ORA_DICT_OBJ_TYPE, ORA_DICT_OBJ_NAME, ORA_LOGIN_USER);
EXCEPTION
    WHEN OTHERS THEN NULL;   -- l'audit ne doit jamais empecher une commande
END;
/

-- LDD (2/2) : alerte et refus si on tente de supprimer une table de l'application
-- (pour une reinstallation complete : ALTER TRIGGER trg_ddl_protection DISABLE; puis ENABLE)
CREATE OR REPLACE TRIGGER trg_ddl_protection
BEFORE DROP ON SCHEMA
BEGIN
    IF ORA_DICT_OBJ_TYPE = 'TABLE'
       AND ORA_DICT_OBJ_NAME IN ('EMPLOYE', 'UTILISATEUR', 'CLIENT', 'CHAMBRE', 'EQUIPEMENT',
                                 'CHAMBRE_EQUIPEMENT', 'RESERVATION', 'MOUVEMENTS_RESERVATION',
                                 'NETTOYAGE', 'NOTIFICATION') THEN
        BEGIN
            prc_audit_ldd('DROP_REFUSE', ORA_DICT_OBJ_TYPE, ORA_DICT_OBJ_NAME, ORA_LOGIN_USER);
        EXCEPTION
            WHEN OTHERS THEN NULL;
        END;
        PKG_MESSAGES.raise_error(PKG_MESSAGES.c_suppression_table_interdite, ORA_DICT_OBJ_NAME);
    END IF;
END;
/

-- INSTANCES UTILISATEURS (1/2) : connexion
--   - les comptes de l'application (table UTILISATEUR) sont journalises
--   - la connexion d'un employe INACTIF est refusee
--   - toute autre erreur laisse la connexion passer (HOTEL et SYSTEM ne sont jamais bloques)
CREATE OR REPLACE TRIGGER trg_logon_utilisateur
AFTER LOGON ON DATABASE
DECLARE
    v_idemp  EMPLOYE.IdEMPLOYE%TYPE;
    v_statut EMPLOYE.STATUT%TYPE;
    v_user   VARCHAR2(128) := SYS_CONTEXT('USERENV', 'SESSION_USER');
BEGIN
    BEGIN
        SELECT e.IdEMPLOYE, e.STATUT INTO v_idemp, v_statut
        FROM UTILISATEUR u JOIN EMPLOYE e ON e.IdEMPLOYE = u.IdEMPLOYE
        WHERE u.Login = LOWER(v_user);
    EXCEPTION
        WHEN OTHERS THEN
            RETURN;   -- compte hors application (ou erreur) : on ne fait rien
    END;

    IF v_statut <> 'ACTIF' THEN
        BEGIN
            prc_audit_connexion(v_user, 'REFUSEE');
        EXCEPTION
            WHEN OTHERS THEN NULL;
        END;
        PKG_MESSAGES.raise_error(PKG_MESSAGES.c_connexion_refusee, v_user);
    END IF;

    BEGIN
        prc_audit_connexion(v_user, 'ACCEPTEE');
    EXCEPTION
        WHEN OTHERS THEN NULL;
    END;
END;
/

-- INSTANCES UTILISATEURS (2/2) : deconnexion (date de fin dans le journal)
CREATE OR REPLACE TRIGGER trg_logoff_utilisateur
BEFORE LOGOFF ON DATABASE
BEGIN
    prc_audit_deconnexion;
EXCEPTION
    WHEN OTHERS THEN NULL;
END;
/
SHOW ERRORS
