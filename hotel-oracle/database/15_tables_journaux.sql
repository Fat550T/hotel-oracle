-- ======================================================================
-- 15) Tables et procedures de journalisation (audit LDD + connexions)
-- A executer en HOTEL, APRES 05_pkg_messages.sql et AVANT 16_triggers_ldd_connexions.sql.
--
-- !! FICHIER RECONSTITUE !!
-- Le script d'origine (1_Tables_journaux.sql) a ete perdu. Ce fichier a ete
-- reecrit a partir de la facon dont il est utilise par 16_triggers_ldd_connexions.sql
-- et tests/04_test_audit_job.sql (noms de tables, de colonnes et de procedures).
-- Il n'a PAS ete execute sur une base Oracle avant publication : a tester.
-- Compatible Oracle 11g XE (pas de colonne identity).
-- ======================================================================

-- ----------------------------------------------------------------------
-- Journal des commandes LDD (CREATE / ALTER / DROP / GRANT...)
-- ----------------------------------------------------------------------
CREATE SEQUENCE seq_audit_ldd START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE AUDIT_LDD (
    IdJournal           NUMBER,
    DATE_EVT            DATE           DEFAULT SYSDATE NOT NULL,
    UTILISATEUR_ORACLE  VARCHAR2(128),
    EVENEMENT           VARCHAR2(30),    -- CREATE, ALTER, DROP, GRANT, ... ou DROP_REFUSE
    TYPE_OBJET          VARCHAR2(30),
    NOM_OBJET           VARCHAR2(128),
    CONSTRAINT pk_audit_ldd PRIMARY KEY (IdJournal)
);

-- ----------------------------------------------------------------------
-- Journal des connexions
-- ----------------------------------------------------------------------
CREATE SEQUENCE seq_audit_connexion START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE AUDIT_CONNEXION (
    IdConnexion         NUMBER,
    UTILISATEUR_ORACLE  VARCHAR2(128)  NOT NULL,
    DATE_CONNEXION      DATE           DEFAULT SYSDATE NOT NULL,
    DATE_DECONNEXION    DATE,
    MACHINE             VARCHAR2(100),
    RESULTAT            VARCHAR2(10)   NOT NULL,
    SESSION_ID          NUMBER,          -- identifiant de session d'audit (pour retrouver la ligne a la deconnexion)
    CONSTRAINT pk_audit_connexion PRIMARY KEY (IdConnexion),
    CONSTRAINT ck_audit_conn_resultat CHECK (RESULTAT IN ('ACCEPTEE', 'REFUSEE'))
);

CREATE INDEX idx_audit_conn_user ON AUDIT_CONNEXION (UTILISATEUR_ORACLE, DATE_DECONNEXION);

-- ----------------------------------------------------------------------
-- Procedures appelees par les triggers.
-- PRAGMA AUTONOMOUS_TRANSACTION : l'ecriture dans le journal est validee
-- independamment de la transaction (ou de l'erreur) qui a declenche le trigger.
-- ----------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE prc_audit_ldd (
    p_evenement IN VARCHAR2,
    p_type      IN VARCHAR2,
    p_nom       IN VARCHAR2,
    p_user      IN VARCHAR2
) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
    INSERT INTO AUDIT_LDD (IdJournal, DATE_EVT, UTILISATEUR_ORACLE, EVENEMENT, TYPE_OBJET, NOM_OBJET)
    VALUES (seq_audit_ldd.NEXTVAL, SYSDATE, p_user, p_evenement, p_type, p_nom);
    COMMIT;
END prc_audit_ldd;
/

CREATE OR REPLACE PROCEDURE prc_audit_connexion (
    p_user     IN VARCHAR2,
    p_resultat IN VARCHAR2      -- 'ACCEPTEE' ou 'REFUSEE'
) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
    INSERT INTO AUDIT_CONNEXION (IdConnexion, UTILISATEUR_ORACLE, DATE_CONNEXION, DATE_DECONNEXION,
                                 MACHINE, RESULTAT, SESSION_ID)
    VALUES (seq_audit_connexion.NEXTVAL, p_user, SYSDATE, NULL,
            SUBSTR(SYS_CONTEXT('USERENV', 'HOST'), 1, 100), p_resultat,
            TO_NUMBER(SYS_CONTEXT('USERENV', 'SESSIONID')));
    COMMIT;
END prc_audit_connexion;
/

CREATE OR REPLACE PROCEDURE prc_audit_deconnexion IS
    PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
    -- renseigne la date de fin de la ligne de CETTE session (sans effet pour un compte non journalise)
    UPDATE AUDIT_CONNEXION
       SET DATE_DECONNEXION = SYSDATE
     WHERE UTILISATEUR_ORACLE = SYS_CONTEXT('USERENV', 'SESSION_USER')
       AND SESSION_ID         = TO_NUMBER(SYS_CONTEXT('USERENV', 'SESSIONID'))
       AND RESULTAT           = 'ACCEPTEE'
       AND DATE_DECONNEXION IS NULL;
    COMMIT;
END prc_audit_deconnexion;
/

SHOW ERRORS
