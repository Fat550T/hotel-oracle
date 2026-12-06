-- Projet SGBD 2ING INFO 2026-2027 : partie 1 (tables et regles d'integrite) - VERSION FINALE
-- Executer avec F5 (Run Script) dans SQL Developer

-- ======================================================================
-- 1. Table EMPLOYE
-- ======================================================================
CREATE SEQUENCE seq_employe START WITH 1 INCREMENT BY 1 NOCACHE;   -- CONDITION : sequence pour les INSERT

CREATE TABLE EMPLOYE (
    IdEMPLOYE     NUMBER,
    NomEmp        VARCHAR2(50)  NOT NULL,
    PrenomEmp     VARCHAR2(50)  NOT NULL,
    TelEmp        VARCHAR2(20),
    EmailEmp      VARCHAR2(100),
    POSTE         VARCHAR2(50)  NOT NULL,
    DATE_EMBAUCHE DATE DEFAULT SYSDATE,
    SALAIRE       NUMBER(10,2),
    STATUT        VARCHAR2(20)  DEFAULT 'ACTIF' NOT NULL,
    -- CONDITION : heures de travail (le receptionniste agit pendant ses heures de travail)
    HEURE_DEBUT   NUMBER(2),
    HEURE_FIN     NUMBER(2),

    CONSTRAINT PK_EMPLOYE PRIMARY KEY (IdEMPLOYE),
    CONSTRAINT UQ_EMPLOYE_EMAIL UNIQUE (EmailEmp),
    CONSTRAINT CK_EMPLOYE_SALAIRE CHECK (SALAIRE IS NULL OR SALAIRE >= 0),
    CONSTRAINT CK_EMPLOYE_STATUT CHECK (STATUT IN ('ACTIF','INACTIF')),
    -- CONDITION : les postes correspondent aux utilisateurs du tableau 1 du sujet
    CONSTRAINT CK_EMPLOYE_POSTE CHECK (POSTE IN
        ('ADMINISTRATEUR','RECEPTIONNISTE','CHEF PERSONNEL','FEMME DE CHAMBRE')),
    CONSTRAINT CK_EMPLOYE_HEURES CHECK (
        (HEURE_DEBUT IS NULL AND HEURE_FIN IS NULL) OR
        (HEURE_DEBUT BETWEEN 0 AND 23 AND HEURE_FIN BETWEEN 1 AND 24
         AND HEURE_FIN > HEURE_DEBUT))
);

-- CONDITION : la forme du telephone et de l'adresse mail est verifiee AVANT la validation
--             de l'ajout (INSERT) ou de la modification (UPDATE)
CREATE OR REPLACE TRIGGER trg_employe_format
BEFORE INSERT OR UPDATE OF TelEmp, EmailEmp ON EMPLOYE
FOR EACH ROW
BEGIN
    :NEW.TelEmp   := TRIM(:NEW.TelEmp);
    :NEW.EmailEmp := LOWER(TRIM(:NEW.EmailEmp));

    -- format tunisien : 8 chiffres, +216 optionnel
    IF :NEW.TelEmp IS NOT NULL
       AND NOT REGEXP_LIKE(:NEW.TelEmp, '^(\+216)?[0-9]{8}$') THEN
        RAISE_APPLICATION_ERROR(-20011,
            'Numero de telephone invalide : ' || :NEW.TelEmp ||
            ' (attendu : 8 chiffres, +216 optionnel)');
    END IF;

    IF :NEW.EmailEmp IS NOT NULL
       AND NOT REGEXP_LIKE(:NEW.EmailEmp,
           '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$') THEN
        RAISE_APPLICATION_ERROR(-20012, 'Adresse email invalide : ' || :NEW.EmailEmp);
    END IF;
END;
/

-- ======================================================================
-- 2. Table UTILISATEUR
-- ======================================================================
CREATE SEQUENCE seq_utilisateur START WITH 1 INCREMENT BY 1 NOCACHE;   -- CONDITION : sequence

CREATE TABLE UTILISATEUR (
    IdUTILISATEUR NUMBER,
    IdEMPLOYE     NUMBER        NOT NULL,
    -- CONDITION : login et mot de passe obligatoires (donnees d'authentification)
    Login         VARCHAR2(20)  NOT NULL,
    MOT_DE_PASSE  VARCHAR2(255) NOT NULL,   -- prevu pour un hash (le hachage se fera dans le package)
    ROLE          VARCHAR2(20)  DEFAULT 'RECEPTIONNISTE' NOT NULL,

    CONSTRAINT PK_UTILISATEUR PRIMARY KEY (IdUTILISATEUR),
    CONSTRAINT UQ_UTILISATEUR_LOGIN UNIQUE (Login),
    CONSTRAINT UQ_UTILISATEUR_EMPLOYE UNIQUE (IdEMPLOYE),
    CONSTRAINT FK_UTILISATEUR_EMPLOYE FOREIGN KEY (IdEMPLOYE) REFERENCES EMPLOYE (IdEMPLOYE),
    -- CONDITION : un login non vide d'au moins 4 caracteres
    CONSTRAINT CK_UTILISATEUR_LOGIN CHECK (LENGTH(TRIM(Login)) >= 4),
    CONSTRAINT CK_UTILISATEUR_ROLE CHECK (ROLE IN
        ('ADMINISTRATEUR','RECEPTIONNISTE','CHEF PERSONNEL','FEMME DE CHAMBRE'))
);

-- ======================================================================
-- 3. Table CLIENT
-- ======================================================================
CREATE SEQUENCE seq_client START WITH 1 INCREMENT BY 1 NOCACHE;   -- CONDITION : sequence

CREATE TABLE CLIENT (
    IdClt      NUMBER,
    -- CONDITION : le nom peut etre celui d'une personne physique ou morale
    TypeClt    VARCHAR2(10)  DEFAULT 'PHYSIQUE' NOT NULL,
    Nomclt     VARCHAR2(50)  NOT NULL,
    PremonClt  VARCHAR2(50),                 -- facultatif : une societe n'a pas de prenom
    TelClt     VARCHAR2(20),
    EmailClt   VARCHAR2(100),

    CONSTRAINT PK_CLIENT PRIMARY KEY (IdClt),
    -- CONDITION : client non ajoute plusieurs fois (meme email ou meme telephone refuses)
    CONSTRAINT UQ_CLIENT_EMAIL UNIQUE (EmailClt),
    CONSTRAINT UQ_CLIENT_TEL UNIQUE (TelClt),
    CONSTRAINT CK_CLIENT_TYPE CHECK (TypeClt IN ('PHYSIQUE','MORALE')),
    -- CONDITION : le prenom est obligatoire uniquement pour une personne physique
    CONSTRAINT CK_CLIENT_PRENOM CHECK (TypeClt = 'MORALE' OR PremonClt IS NOT NULL)
);

-- CONDITION : la forme du telephone et de l'adresse mail est verifiee AVANT la validation
--             de l'ajout (INSERT) ou de la modification (UPDATE)
CREATE OR REPLACE TRIGGER trg_client_format
BEFORE INSERT OR UPDATE OF TelClt, EmailClt ON CLIENT
FOR EACH ROW
BEGIN
    :NEW.TelClt   := TRIM(:NEW.TelClt);
    :NEW.EmailClt := LOWER(TRIM(:NEW.EmailClt));   -- evite les doublons dus a la casse

    -- format international : + optionnel puis 8 a 15 chiffres (clients etrangers acceptes)
    IF :NEW.TelClt IS NOT NULL
       AND NOT REGEXP_LIKE(:NEW.TelClt, '^\+?[0-9]{8,15}$') THEN
        RAISE_APPLICATION_ERROR(-20002,
            'Numero de telephone invalide : ' || :NEW.TelClt ||
            ' (attendu : 8 a 15 chiffres, + optionnel)');
    END IF;

    IF :NEW.EmailClt IS NOT NULL
       AND NOT REGEXP_LIKE(:NEW.EmailClt,
           '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$') THEN
        RAISE_APPLICATION_ERROR(-20003, 'Adresse email invalide : ' || :NEW.EmailClt);
    END IF;
END;
/

-- CONDITION : le meme client ne peut etre ajoute plusieurs fois (verification a l'insertion).
--   Meme type + nom + prenom (casse et espaces ignores) ET impossible de les distinguer :
--   un homonyme est accepte seulement si les deux emails sont renseignes et differents,
--   ou si les deux telephones sont renseignes et differents.
--   Compound trigger : pas d'ORA-04091, meme pour INSERT ALL / INSERT ... SELECT.
CREATE OR REPLACE TRIGGER trg_client_doublon
FOR INSERT ON CLIENT
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF CLIENT.IdClt%TYPE INDEX BY PLS_INTEGER;
    v_ids t_ids;

    AFTER EACH ROW IS
    BEGIN
        v_ids(v_ids.COUNT + 1) := :NEW.IdClt;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_nb  NUMBER;
        v_nom CLIENT.Nomclt%TYPE;
    BEGIN
        FOR i IN 1 .. v_ids.COUNT LOOP
            SELECT COUNT(*), MAX(n.Nomclt) INTO v_nb, v_nom
            FROM CLIENT n
            JOIN CLIENT c
              ON c.IdClt <> n.IdClt
             AND c.TypeClt = n.TypeClt
             AND UPPER(TRIM(c.Nomclt)) = UPPER(TRIM(n.Nomclt))
             AND (n.TypeClt = 'MORALE'
                  OR UPPER(TRIM(c.PremonClt)) = UPPER(TRIM(n.PremonClt)))
             AND NOT (   (c.EmailClt IS NOT NULL AND n.EmailClt IS NOT NULL AND c.EmailClt <> n.EmailClt)
                      OR (c.TelClt   IS NOT NULL AND n.TelClt   IS NOT NULL AND c.TelClt   <> n.TelClt))
            WHERE n.IdClt = v_ids(i);

            IF v_nb > 0 THEN
                RAISE_APPLICATION_ERROR(-20001,
                    'Client deja existant : ' || v_nom ||
                    ' (meme identite, sans email ni telephone different)');
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_client_doublon;
/

-- ======================================================================
-- 4. Tables CHAMBRE, EQUIPEMENT, CHAMBRE_EQUIPEMENT
-- ======================================================================
CREATE SEQUENCE seq_equipement START WITH 1 INCREMENT BY 1 NOCACHE;   -- CONDITION : sequence

CREATE TABLE CHAMBRE (
    NumChambre   VARCHAR2(10)  NOT NULL,
    TypeChambre  VARCHAR2(30)  NOT NULL,
    CAPACITE     NUMBER(2)     NOT NULL,     -- sert a verifier le nombre de personnes (reservation)
    PRIX_NUIT    NUMBER(10,2)  NOT NULL,
    -- CONDITION : preciser la position de la chambre par rapport a la mer
    POSITION_MER VARCHAR2(20)  NOT NULL,
    -- CONDITION : statut mis a jour par le trigger trg_reservation_statut_chambre (section 5)
    STATUT       VARCHAR2(20)  DEFAULT 'DISPONIBLE' NOT NULL,

    CONSTRAINT PK_CHAMBRE PRIMARY KEY (NumChambre),
    CONSTRAINT CK_CHAMBRE_TYPE CHECK (TypeChambre IN ('SIMPLE','DOUBLE','TWIN','FAMILIALE','SUITE')),
    CONSTRAINT CK_CHAMBRE_CAPACITE CHECK (CAPACITE BETWEEN 1 AND 10),
    CONSTRAINT CK_CHAMBRE_PRIX CHECK (PRIX_NUIT >= 0),
    CONSTRAINT CK_CHAMBRE_POSITION CHECK (POSITION_MER IN
        ('FACE MER','VUE LATERALE','COTE JARDIN','COTE PISCINE')),
    CONSTRAINT CK_CHAMBRE_STATUT CHECK (STATUT IN ('DISPONIBLE','OCCUPEE','MAINTENANCE'))
);

-- CONDITION : preciser l'ensemble des equipements de chaque chambre
--             (plusieurs equipements par chambre -> table d'association)
CREATE TABLE EQUIPEMENT (
    IdEquip       NUMBER,
    LibelleEquip  VARCHAR2(50) NOT NULL,

    CONSTRAINT PK_EQUIPEMENT PRIMARY KEY (IdEquip),
    CONSTRAINT UQ_EQUIPEMENT_LIBELLE UNIQUE (LibelleEquip)
);

CREATE TABLE CHAMBRE_EQUIPEMENT (
    NumChambre  VARCHAR2(10) NOT NULL,
    IdEquip     NUMBER       NOT NULL,

    CONSTRAINT PK_CHAMBRE_EQUIP PRIMARY KEY (NumChambre, IdEquip),
    CONSTRAINT FK_CE_CHAMBRE FOREIGN KEY (NumChambre) REFERENCES CHAMBRE (NumChambre) ON DELETE CASCADE,
    CONSTRAINT FK_CE_EQUIP   FOREIGN KEY (IdEquip)    REFERENCES EQUIPEMENT (IdEquip)
);

-- ======================================================================
-- 5. Tables RESERVATION et MOUVEMENTS_RESERVATION
-- ======================================================================
CREATE SEQUENCE seq_reservation START WITH 1 INCREMENT BY 1 NOCACHE;   -- CONDITION : sequence

CREATE TABLE RESERVATION (
    NumReserv         NUMBER,
    IdClt             NUMBER        NOT NULL,
    NumChambre        VARCHAR2(10)  NOT NULL,
    NbrPersonne       NUMBER(2)     NOT NULL,    -- controle vs capacite dans trg_reservation_regles
    DATE_ARRIVEE      DATE          NOT NULL,
    DATE_DEPART       DATE          NOT NULL,
    DATE_RESERVATION  DATE          DEFAULT SYSDATE NOT NULL,
    -- CONDITION : statuts Confirmee -> Terminee ou Confirmee -> Annulee
    --             (une reservation est toujours creee a l'etat CONFIRMEE)
    STATUT            VARCHAR2(20)  DEFAULT 'CONFIRMEE' NOT NULL,
    MONTANT_TOTAL     NUMBER(10,2)  NOT NULL,    -- calcule par le trigger (nuitees x prix)
    MONTANT_Reserv    NUMBER(10,2)  NOT NULL,    -- frais de reservation (acompte)
    -- CONDITION : "payement des frais de reservation" : O = acompte recu, N = non recu
    PAYE              CHAR(1)       DEFAULT 'N' NOT NULL,

    CONSTRAINT PK_RESERVATION PRIMARY KEY (NumReserv),
    CONSTRAINT FK_RES_CLIENT  FOREIGN KEY (IdClt)      REFERENCES CLIENT (IdClt),
    CONSTRAINT FK_RES_CHAMBRE FOREIGN KEY (NumChambre) REFERENCES CHAMBRE (NumChambre),
    -- CONDITION : au moins une nuitee (depart strictement apres l'arrivee)
    CONSTRAINT CK_RES_DATES   CHECK (DATE_DEPART > DATE_ARRIVEE),
    CONSTRAINT CK_RES_NBPERS  CHECK (NbrPersonne >= 1),
    CONSTRAINT CK_RES_STATUT  CHECK (STATUT IN ('CONFIRMEE','ANNULEE','TERMINEE')),
    -- CONDITION : la reservation comporte le montant de l'acompte (Montant_reserv)
    CONSTRAINT CK_RES_MONTANT CHECK (MONTANT_Reserv > 0 AND MONTANT_TOTAL >= 0
                                     AND MONTANT_Reserv <= MONTANT_TOTAL),
    CONSTRAINT CK_RES_PAYE    CHECK (PAYE IN ('O','N'))
);

-- CONDITION : historique des modifications de dates et des annulations
--             (table Mouvements_Reservation demandee dans le sujet)
CREATE SEQUENCE seq_mouvement START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE MOUVEMENTS_RESERVATION (
    IdMouv          NUMBER,
    DATE_MOUV       DATE          DEFAULT SYSDATE NOT NULL,   -- SYSDATE du sujet
    TYPE_MOUV       VARCHAR2(20)  NOT NULL,                   -- MODIF_DATES ou ANNULATION
    NumReserv       NUMBER        NOT NULL,                   -- Numreserv du sujet
    IdClt           NUMBER        NOT NULL,                   -- idclt du sujet
    MONTANT_Reserv  NUMBER(10,2),                             -- Montant_reserv du sujet
    DATE_DEB        DATE,                                     -- Date_deb du sujet (anciennes dates)
    DATE_FIN        DATE,                                     -- Date_Fin du sujet (anciennes dates)
    NOUV_DATE_DEB   DATE,                                     -- nouvelles dates (NULL pour une annulation)
    NOUV_DATE_FIN   DATE,

    CONSTRAINT PK_MOUVEMENT PRIMARY KEY (IdMouv),
    CONSTRAINT FK_MOUV_RES  FOREIGN KEY (NumReserv) REFERENCES RESERVATION (NumReserv),
    CONSTRAINT CK_MOUV_TYPE CHECK (TYPE_MOUV IN ('MODIF_DATES','ANNULATION'))
);

-- ===== TRIGGER 1 : regles metier =====
CREATE OR REPLACE TRIGGER trg_reservation_regles
BEFORE INSERT OR UPDATE ON RESERVATION
FOR EACH ROW
DECLARE
    v_cap    CHAMBRE.CAPACITE%TYPE;
    v_prix   CHAMBRE.PRIX_NUIT%TYPE;
    v_statut CHAMBRE.STATUT%TYPE;
BEGIN
    BEGIN
        SELECT CAPACITE, PRIX_NUIT, STATUT INTO v_cap, v_prix, v_statut
        FROM CHAMBRE WHERE NumChambre = :NEW.NumChambre;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20030, 'Chambre inexistante : ' || :NEW.NumChambre);
    END;

    :NEW.DATE_ARRIVEE := TRUNC(:NEW.DATE_ARRIVEE);
    :NEW.DATE_DEPART  := TRUNC(:NEW.DATE_DEPART);

    -- CONDITION : au moins une nuitee
    IF :NEW.DATE_DEPART <= :NEW.DATE_ARRIVEE THEN
        RAISE_APPLICATION_ERROR(-20036, 'La reservation doit comporter au moins une nuitee');
    END IF;

    -- CONDITION : verifier le nombre de personnes par rapport a la capacite de la chambre
    IF :NEW.NbrPersonne > v_cap THEN
        RAISE_APPLICATION_ERROR(-20031,
            'Capacite depassee : la chambre ' || :NEW.NumChambre ||
            ' accepte ' || v_cap || ' personne(s) maximum');
    END IF;

    IF INSERTING THEN
        -- CONDITION : date d'arrivee superieure ou egale a la date systeme
        IF :NEW.DATE_ARRIVEE < TRUNC(SYSDATE) THEN
            RAISE_APPLICATION_ERROR(-20032,
                'La date d''arrivee doit etre superieure ou egale a la date du jour');
        END IF;

        -- CONDITION : une reservation est creee a l'etat Confirmee
        IF :NEW.STATUT <> 'CONFIRMEE' THEN
            RAISE_APPLICATION_ERROR(-20035, 'Une reservation doit etre creee a l''etat CONFIRMEE');
        END IF;

        -- CONDITION : chambre reservable "sous reserve de son etat" (pas en maintenance)
        IF v_statut = 'MAINTENANCE' THEN
            RAISE_APPLICATION_ERROR(-20037,
                'Chambre ' || :NEW.NumChambre || ' en maintenance : non reservable');
        END IF;
    ELSE
        -- CONDITION : seule une reservation Confirmee peut evoluer
        --             (Confirmee -> Terminee ou Confirmee -> Annulee, jamais l'inverse)
        IF :OLD.STATUT <> 'CONFIRMEE' THEN
            RAISE_APPLICATION_ERROR(-20033,
                'Reservation ' || :OLD.STATUT || ' : modification impossible');
        END IF;

        -- CONDITION : modification des dates -> la nouvelle arrivee reste >= date systeme
        IF :NEW.DATE_ARRIVEE <> :OLD.DATE_ARRIVEE
           AND :NEW.DATE_ARRIVEE < TRUNC(SYSDATE) THEN
            RAISE_APPLICATION_ERROR(-20032, 'La nouvelle date d''arrivee doit etre >= date du jour');
        END IF;
    END IF;

    -- Calcul automatique du montant total (nuitees x prix) a la creation ou si dates/chambre changent
    IF INSERTING
       OR :NEW.DATE_ARRIVEE <> :OLD.DATE_ARRIVEE
       OR :NEW.DATE_DEPART  <> :OLD.DATE_DEPART
       OR :NEW.NumChambre   <> :OLD.NumChambre THEN
        :NEW.MONTANT_TOTAL := (:NEW.DATE_DEPART - :NEW.DATE_ARRIVEE) * v_prix;
    END IF;

    -- l'acompte ne peut pas depasser le montant total (ex. sejour raccourci apres paiement)
    IF :NEW.MONTANT_Reserv > :NEW.MONTANT_TOTAL THEN
        RAISE_APPLICATION_ERROR(-20038,
            'Acompte (' || :NEW.MONTANT_Reserv || ') superieur au montant total (' ||
            :NEW.MONTANT_TOTAL || ')');
    END IF;
END;
/

-- ===== TRIGGER 2 : historique =====
CREATE OR REPLACE TRIGGER trg_reservation_historique
AFTER UPDATE OF DATE_ARRIVEE, DATE_DEPART, STATUT ON RESERVATION
FOR EACH ROW
BEGIN
    -- CONDITION : toute annulation est enregistree dans l'historique
    IF :NEW.STATUT = 'ANNULEE' AND :OLD.STATUT <> 'ANNULEE' THEN
        INSERT INTO MOUVEMENTS_RESERVATION
            (IdMouv, DATE_MOUV, TYPE_MOUV, NumReserv, IdClt, MONTANT_Reserv,
             DATE_DEB, DATE_FIN, NOUV_DATE_DEB, NOUV_DATE_FIN)
        VALUES (seq_mouvement.NEXTVAL, SYSDATE, 'ANNULATION', :OLD.NumReserv,
                :OLD.IdClt, :OLD.MONTANT_Reserv, :OLD.DATE_ARRIVEE, :OLD.DATE_DEPART, NULL, NULL);
    END IF;

    -- CONDITION : toute modification de dates est enregistree (anciennes ET nouvelles dates)
    IF :NEW.DATE_ARRIVEE <> :OLD.DATE_ARRIVEE
       OR :NEW.DATE_DEPART <> :OLD.DATE_DEPART THEN
        INSERT INTO MOUVEMENTS_RESERVATION
            (IdMouv, DATE_MOUV, TYPE_MOUV, NumReserv, IdClt, MONTANT_Reserv,
             DATE_DEB, DATE_FIN, NOUV_DATE_DEB, NOUV_DATE_FIN)
        VALUES (seq_mouvement.NEXTVAL, SYSDATE, 'MODIF_DATES', :OLD.NumReserv,
                :OLD.IdClt, :OLD.MONTANT_Reserv, :OLD.DATE_ARRIVEE, :OLD.DATE_DEPART,
                :NEW.DATE_ARRIVEE, :NEW.DATE_DEPART);
    END IF;
END;
/

-- ===== TRIGGER 3 : disponibilite (compound trigger : evite l'erreur ORA-04091) =====
CREATE OR REPLACE TRIGGER trg_reservation_dispo
FOR INSERT OR UPDATE OF NumChambre, DATE_ARRIVEE, DATE_DEPART, STATUT ON RESERVATION
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF RESERVATION.NumReserv%TYPE INDEX BY PLS_INTEGER;
    v_ids t_ids;

    AFTER EACH ROW IS
    BEGIN
        IF :NEW.STATUT = 'CONFIRMEE' THEN
            v_ids(v_ids.COUNT + 1) := :NEW.NumReserv;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_nb NUMBER;
    BEGIN
        FOR i IN 1 .. v_ids.COUNT LOOP
            -- CONDITION : Confirmee = chambre bloquee pour la periode concernee
            -- CONDITION : modification des dates = nouvelle verification de disponibilite
            -- Une reservation ANNULEE ou TERMINEE ne bloque plus la chambre : elle redevient reservable.
            SELECT COUNT(*) INTO v_nb
            FROM RESERVATION n
            JOIN RESERVATION r
              ON r.NumChambre = n.NumChambre
             AND r.NumReserv <> n.NumReserv
             AND r.STATUT = 'CONFIRMEE'
             AND r.DATE_ARRIVEE < n.DATE_DEPART
             AND r.DATE_DEPART  > n.DATE_ARRIVEE
            WHERE n.NumReserv = v_ids(i);

            IF v_nb > 0 THEN
                RAISE_APPLICATION_ERROR(-20034,
                    'Chambre deja reservee sur tout ou partie de cette periode');
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_reservation_dispo;
/

-- ===== TRIGGER 4 : statut de la chambre (condition de la table CHAMBRE) =====
CREATE OR REPLACE TRIGGER trg_reservation_statut_chambre
AFTER INSERT OR UPDATE OF STATUT, DATE_ARRIVEE, DATE_DEPART, NumChambre ON RESERVATION
FOR EACH ROW
BEGIN
    -- CONDITION : chambre OCCUPEE des le debut du sejour, a condition que la reservation soit Confirmee
    IF :NEW.STATUT = 'CONFIRMEE'
       AND TRUNC(SYSDATE) >= TRUNC(:NEW.DATE_ARRIVEE)
       AND TRUNC(SYSDATE) <  TRUNC(:NEW.DATE_DEPART) THEN
        UPDATE CHAMBRE SET STATUT = 'OCCUPEE'
        WHERE NumChambre = :NEW.NumChambre AND STATUT = 'DISPONIBLE';   -- MAINTENANCE jamais ecrasee

    -- CONDITION : chambre DISPONIBLE a la fin du sejour (Confirmee -> Terminee)
    ELSIF UPDATING AND :OLD.STATUT = 'CONFIRMEE' AND :NEW.STATUT = 'TERMINEE' THEN
        UPDATE CHAMBRE SET STATUT = 'DISPONIBLE'
        WHERE NumChambre = :NEW.NumChambre AND STATUT = 'OCCUPEE';

    -- CONDITION : annulation d'un sejour en cours -> la chambre redevient disponible
    ELSIF UPDATING AND :OLD.STATUT = 'CONFIRMEE' AND :NEW.STATUT = 'ANNULEE'
          AND TRUNC(SYSDATE) >= TRUNC(:OLD.DATE_ARRIVEE)
          AND TRUNC(SYSDATE) <  TRUNC(:OLD.DATE_DEPART) THEN
        UPDATE CHAMBRE SET STATUT = 'DISPONIBLE'
        WHERE NumChambre = :OLD.NumChambre AND STATUT = 'OCCUPEE';
    END IF;
END;
/

-- ===== PROCEDURES de passage automatique de statut =====
-- CONDITION : Terminee = le client a effectue son sejour et a quitte l'hotel
CREATE OR REPLACE PROCEDURE terminer_sejours IS
BEGIN
    UPDATE RESERVATION SET STATUT = 'TERMINEE'
    WHERE STATUT = 'CONFIRMEE' AND DATE_DEPART <= TRUNC(SYSDATE);
END;
/

-- CONDITION : Annulee automatiquement si, le jour d'arrivee, il n'y a pas eu de payement.
--             La chambre redevient reservable (trg_reservation_dispo ne compte que les CONFIRMEE),
--             sous reserve de son etat (MAINTENANCE n'est jamais ecrase).
CREATE OR REPLACE PROCEDURE annuler_non_payees IS
BEGIN
    UPDATE RESERVATION SET STATUT = 'ANNULEE'
    WHERE STATUT = 'CONFIRMEE' AND PAYE = 'N' AND DATE_ARRIVEE <= TRUNC(SYSDATE);
END;
/

-- CONDITION : chambre OCCUPEE des le debut du sejour meme sans action humaine
--             (le UPDATE de STATUT declenche trg_reservation_statut_chambre)
CREATE OR REPLACE PROCEDURE demarrer_sejours IS
BEGIN
    UPDATE RESERVATION SET STATUT = STATUT
    WHERE STATUT = 'CONFIRMEE'
      AND DATE_ARRIVEE <= TRUNC(SYSDATE) AND DATE_DEPART > TRUNC(SYSDATE);
END;
/

-- Traitement quotidien (l'ordre compte : liberer, annuler, puis occuper)
CREATE OR REPLACE PROCEDURE maj_reservations_quotidien IS
BEGIN
    terminer_sejours;
    annuler_non_payees;
    demarrer_sejours;
END;
/

-- JOB PLANIFIE (OPTIONNEL) : a decommenter apres le chargement des donnees.
-- Une fois actif, il annule chaque jour a 14h les reservations non payees dont l'arrivee est atteinte.
/*
-- CONDITION : annulation automatique le jour d'arrivee -> il faut un traitement planifie.
--   Execution quotidienne a 14h00 (apres les departs, modifiable via BYHOUR).
--   Necessite le privilege CREATE JOB : en SYS, faire  GRANT CREATE JOB TO <votre_user>;
BEGIN
    BEGIN
        DBMS_SCHEDULER.DROP_JOB('JOB_MAJ_RESERVATIONS', TRUE);
    EXCEPTION WHEN OTHERS THEN NULL;   -- le job n'existe pas encore
    END;

    DBMS_SCHEDULER.CREATE_JOB(
        job_name        => 'JOB_MAJ_RESERVATIONS',
        job_type        => 'STORED_PROCEDURE',
        job_action      => 'MAJ_RESERVATIONS_QUOTIDIEN',
        start_date      => SYSTIMESTAMP,
        repeat_interval => 'FREQ=DAILY;BYHOUR=14;BYMINUTE=0;BYSECOND=0',
        enabled         => TRUE,
        comments        => 'Terminer les sejours, annuler les reservations non payees, occuper les chambres');
END;
/
*/

-- ======================================================================
-- 6. Table NETTOYAGE
-- ======================================================================
CREATE SEQUENCE seq_nettoyage START WITH 1 INCREMENT BY 1 NOCACHE;   -- CONDITION : sequence

CREATE TABLE NETTOYAGE (
    IdNet              NUMBER,
    NumChambre         VARCHAR2(10)  NOT NULL,
    DATE_NETTOYAGE     DATE          NOT NULL,
    IdEMPLOYE          NUMBER        NOT NULL,
    -- CONDITION : max 5 chambres par employe et par demi-journee (la demi-journee est memorisee)
    PERIODE            VARCHAR2(10)  NOT NULL,
    -- CONDITION : une chambre peut etre nettoyee une 2e fois le meme jour par le meme employe
    NOMBRE_NETTOYAGES  NUMBER(2)     DEFAULT 1 NOT NULL,
    -- CONDITION : la raison du 2e nettoyage est mise dans l'observation
    OBSERVATION        VARCHAR2(255),
    -- CONDITION : etats dans l'ordre PROGRAMMER -> ENCOURS -> TERMINER
    EtatNet            VARCHAR2(20)  DEFAULT 'PROGRAMMER' NOT NULL,
    -- CONDITION : annulation logique (la ligne n'est jamais supprimee)
    ANNULE             CHAR(1)       DEFAULT 'N' NOT NULL,

    CONSTRAINT PK_NETTOYAGE PRIMARY KEY (IdNet),
    CONSTRAINT FK_NETTOYAGE_CHAMBRE FOREIGN KEY (NumChambre) REFERENCES CHAMBRE (NumChambre),
    CONSTRAINT FK_NETTOYAGE_EMPLOYE FOREIGN KEY (IdEMPLOYE)  REFERENCES EMPLOYE (IdEMPLOYE),
    CONSTRAINT CK_NET_ETAT    CHECK (EtatNet IN ('PROGRAMMER','ENCOURS','TERMINER')),
    CONSTRAINT CK_NET_PERIODE CHECK (PERIODE IN ('MATIN','APRES-MIDI')),
    CONSTRAINT CK_NET_NOMBRE  CHECK (NOMBRE_NETTOYAGES >= 1),
    CONSTRAINT CK_NET_ANNULE  CHECK (ANNULE IN ('O','N')),
    -- CONDITION : si la chambre est nettoyee plus d'une fois, l'observation est obligatoire
    CONSTRAINT CK_NET_OBS     CHECK (NOMBRE_NETTOYAGES = 1 OR OBSERVATION IS NOT NULL)
);

-- CONDITION (table CHAMBRE) : un seul nettoyage ACTIF par chambre et par jour ; un nettoyage
--             annule ne compte pas, donc la chambre peut etre reprogrammee le meme jour.
CREATE UNIQUE INDEX uq_net_actif ON NETTOYAGE (
    CASE WHEN ANNULE = 'N' THEN NumChambre END,
    CASE WHEN ANNULE = 'N' THEN DATE_NETTOYAGE END);

CREATE OR REPLACE TRIGGER trg_nettoyage_regles
BEFORE INSERT OR UPDATE ON NETTOYAGE
FOR EACH ROW
DECLARE
    v_poste  EMPLOYE.POSTE%TYPE;
    v_statut EMPLOYE.STATUT%TYPE;
BEGIN
    IF INSERTING THEN
        :NEW.DATE_NETTOYAGE := TRUNC(:NEW.DATE_NETTOYAGE);

        -- CONDITION : le nettoyage est affecte a une femme de chambre en service
        BEGIN
            SELECT POSTE, STATUT INTO v_poste, v_statut
            FROM EMPLOYE WHERE IdEMPLOYE = :NEW.IdEMPLOYE;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(-20040, 'Employe inexistant : ' || :NEW.IdEMPLOYE);
        END;
        IF v_poste <> 'FEMME DE CHAMBRE' OR v_statut <> 'ACTIF' THEN
            RAISE_APPLICATION_ERROR(-20041,
                'Le nettoyage doit etre affecte a une femme de chambre active');
        END IF;

        -- CONDITION : on ne programme pas un nettoyage dans le passe
        IF :NEW.DATE_NETTOYAGE < TRUNC(SYSDATE) THEN
            RAISE_APPLICATION_ERROR(-20049, 'La date de nettoyage ne peut pas etre dans le passe');
        END IF;

        -- CONDITION : etats dans l'ordre -> tout nettoyage commence a PROGRAMMER
        IF :NEW.EtatNet <> 'PROGRAMMER' THEN
            RAISE_APPLICATION_ERROR(-20042, 'Un nettoyage doit etre cree a l''etat PROGRAMMER');
        END IF;
        IF :NEW.ANNULE <> 'N' THEN
            RAISE_APPLICATION_ERROR(-20050, 'Un nettoyage ne peut pas etre cree deja annule');
        END IF;

        -- (la limite de 5 chambres par demi-journee est controlee par trg_nettoyage_max5)

    ELSE  -- UPDATING
        -- CONDITION (Modifier) : seuls le nombre, l'etat et l'observation sont modifiables
        --                        (l'annulation logique passe par ANNULE)
        IF :NEW.IdNet <> :OLD.IdNet OR :NEW.NumChambre <> :OLD.NumChambre
           OR :NEW.DATE_NETTOYAGE <> :OLD.DATE_NETTOYAGE
           OR :NEW.IdEMPLOYE <> :OLD.IdEMPLOYE OR :NEW.PERIODE <> :OLD.PERIODE THEN
            RAISE_APPLICATION_ERROR(-20044,
                'Seuls le nombre, l''etat et l''observation sont modifiables');
        END IF;

        -- CONDITION (Annulation) : l'annulation logique est definitive
        IF :OLD.ANNULE = 'O' THEN
            RAISE_APPLICATION_ERROR(-20045, 'Nettoyage annule : modification impossible');
        END IF;

        IF :NEW.ANNULE = 'O' THEN
            -- CONDITION (Annulation) : seulement tant que le nettoyage n'a pas commence
            IF :OLD.EtatNet <> 'PROGRAMMER' THEN
                RAISE_APPLICATION_ERROR(-20046,
                    'Annulation impossible : le nettoyage est deja commence');
            END IF;
        ELSE
            -- CONDITION (Modifier) : modification du nombre, de l'etat ou de l'observation
            --   le jour du nettoyage seulement (date de nettoyage = date systeme)
            IF (   :NEW.NOMBRE_NETTOYAGES <> :OLD.NOMBRE_NETTOYAGES
                OR :NEW.EtatNet <> :OLD.EtatNet
                OR (:NEW.OBSERVATION IS NULL     AND :OLD.OBSERVATION IS NOT NULL)
                OR (:NEW.OBSERVATION IS NOT NULL AND :OLD.OBSERVATION IS NULL)
                OR :NEW.OBSERVATION <> :OLD.OBSERVATION)
               AND TRUNC(:OLD.DATE_NETTOYAGE) <> TRUNC(SYSDATE) THEN
                RAISE_APPLICATION_ERROR(-20047,
                    'Modification possible uniquement le jour du nettoyage');
            END IF;

            -- le nombre de nettoyages ne peut qu'augmenter
            IF :NEW.NOMBRE_NETTOYAGES < :OLD.NOMBRE_NETTOYAGES THEN
                RAISE_APPLICATION_ERROR(-20051, 'Le nombre de nettoyages ne peut pas diminuer');
            END IF;

            -- CONDITION : ordre des etats PROGRAMMER -> ENCOURS -> TERMINER
            --             (ENCOURS -> TERMINER le jour meme : controle ci-dessus)
            IF :NEW.EtatNet <> :OLD.EtatNet THEN
                IF NOT (   (:OLD.EtatNet = 'PROGRAMMER' AND :NEW.EtatNet = 'ENCOURS')
                        OR (:OLD.EtatNet = 'ENCOURS'    AND :NEW.EtatNet = 'TERMINER')) THEN
                    RAISE_APPLICATION_ERROR(-20048,
                        'Transition interdite : ' || :OLD.EtatNet || ' -> ' || :NEW.EtatNet);
                END IF;
            END IF;
        END IF;
    END IF;
END;
/

-- CONDITION : max 5 chambres par employe et par demi-journee.
--   Compound trigger : pas d'ORA-04091, meme pour INSERT ALL / INSERT ... SELECT.
CREATE OR REPLACE TRIGGER trg_nettoyage_max5
FOR INSERT ON NETTOYAGE
COMPOUND TRIGGER
    TYPE t_rec IS RECORD (
        emp NETTOYAGE.IdEMPLOYE%TYPE,
        dt  NETTOYAGE.DATE_NETTOYAGE%TYPE,
        per NETTOYAGE.PERIODE%TYPE);
    TYPE t_tab IS TABLE OF t_rec INDEX BY PLS_INTEGER;
    v_tab t_tab;

    AFTER EACH ROW IS
        v_r t_rec;
    BEGIN
        v_r.emp := :NEW.IdEMPLOYE;
        v_r.dt  := :NEW.DATE_NETTOYAGE;
        v_r.per := :NEW.PERIODE;
        v_tab(v_tab.COUNT + 1) := v_r;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_nb NUMBER;
    BEGIN
        FOR i IN 1 .. v_tab.COUNT LOOP
            SELECT COUNT(*) INTO v_nb FROM NETTOYAGE
            WHERE IdEMPLOYE = v_tab(i).emp AND DATE_NETTOYAGE = v_tab(i).dt
              AND PERIODE = v_tab(i).per AND ANNULE = 'N';
            IF v_nb > 5 THEN
                RAISE_APPLICATION_ERROR(-20043,
                    'Maximum 5 chambres par demi-journee pour l''employe ' || v_tab(i).emp);
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_nettoyage_max5;
/

-- CONDITION (table CHAMBRE) : une chambre doit etre nettoyee au moins une fois a une date donnee.
--   Une contrainte ne peut pas detecter une ligne absente : cette vue liste les chambres
--   sans nettoyage actif aujourd'hui (a consulter avant d'affecter les nettoyages).
CREATE OR REPLACE VIEW VW_CHAMBRES_NON_NETTOYEES AS
SELECT c.NumChambre, c.TypeChambre, c.STATUT
FROM CHAMBRE c
WHERE NOT EXISTS (
    SELECT 1 FROM NETTOYAGE n
    WHERE n.NumChambre = c.NumChambre
      AND n.DATE_NETTOYAGE = TRUNC(SYSDATE)
      AND n.ANNULE = 'N');

-- ======================================================================
-- 7. Index
-- ======================================================================
-- Controle de disponibilite et recherche de reservation par chambre et par date
CREATE INDEX idx_res_chambre_dates ON RESERVATION (NumChambre, STATUT, DATE_ARRIVEE, DATE_DEPART);
-- Recherche de reservation par client (et cle etrangere)
CREATE INDEX idx_res_client        ON RESERVATION (IdClt);
-- Recherche de reservation par date + traitements quotidiens (arrivees, departs)
CREATE INDEX idx_res_dates         ON RESERVATION (DATE_ARRIVEE, DATE_DEPART);
-- Cle etrangere de l'historique
CREATE INDEX idx_mouv_res          ON MOUVEMENTS_RESERVATION (NumReserv);
-- Cle etrangere vers les equipements
CREATE INDEX idx_ce_equip          ON CHAMBRE_EQUIPEMENT (IdEquip);
-- Anti-doublon client (trigger) et recherche par nom
CREATE INDEX idx_client_nom        ON CLIENT (UPPER(TRIM(Nomclt)), UPPER(TRIM(PremonClt)));
-- Recherche des employes par poste
CREATE INDEX idx_employe_poste     ON EMPLOYE (POSTE, STATUT);
-- Recherche des chambres par statut
CREATE INDEX idx_chambre_statut    ON CHAMBRE (STATUT);
-- Nettoyage : cle etrangere vers la chambre, recherche par employe et par date
CREATE INDEX idx_net_chambre       ON NETTOYAGE (NumChambre);
CREATE INDEX idx_net_employe_date  ON NETTOYAGE (IdEMPLOYE, DATE_NETTOYAGE, PERIODE);
CREATE INDEX idx_net_date          ON NETTOYAGE (DATE_NETTOYAGE);
