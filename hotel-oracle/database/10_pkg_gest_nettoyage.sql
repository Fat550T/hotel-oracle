-- ======================================================================
-- CAS D'UTILISATION : GESTION DU NETTOYAGE
-- Package PKG_GEST_NETTOYAGE
--
-- Les regles du sujet sont deja garanties par les triggers de la base
-- (trg_nettoyage_regles, trg_nettoyage_max5) et l'index uq_net_actif.
-- Le package les utilise et fournit les messages et les controles de profil.
-- Aucun COMMIT : c'est l'application appelante qui valide.
--
-- Profil : si la session est connectee avec le compte Oracle d'une FEMME DE CHAMBRE,
-- elle ne voit et ne modifie que SES nettoyages, et seulement leur etat.
-- (Connectee en HOTEL, aucune restriction : c'est le proprietaire du schema.)
-- Ordre : 05_pkg_messages.sql -> CE FICHIER -> tests/01_test_nettoyage.sql
-- ======================================================================

CREATE OR REPLACE PACKAGE PKG_GEST_NETTOYAGE AS

    -- AJOUTER : programme le nettoyage d'une chambre (etat PROGRAMMER). Chef du personnel.
    PROCEDURE affecter (p_numchambre IN VARCHAR2, p_date IN DATE, p_idemploye IN NUMBER,
                        p_periode IN VARCHAR2, p_id OUT NUMBER);

    -- MODIFIER : nombre, etat et/ou observation (valeurs NULL = inchangees), le jour meme seulement
    PROCEDURE modifier (p_idnet IN NUMBER, p_nombre IN NUMBER DEFAULT NULL,
                        p_etat IN VARCHAR2 DEFAULT NULL, p_observation IN VARCHAR2 DEFAULT NULL);

    -- Fait avancer l'etat : PROGRAMMER -> ENCOURS -> TERMINER (pour la femme de chambre)
    PROCEDURE avancer_etat (p_idnet IN NUMBER);

    -- ANNULER : annulation logique (seulement tant que le nettoyage est a l'etat PROGRAMMER)
    PROCEDURE annuler (p_idnet IN NUMBER);

    -- CHERCHER / CONSULTER : par chambre, date, employe et/ou etat (criteres facultatifs).
    -- Les observations sont dans la colonne OBSERVATION. p_inclure_annules = 'O' pour voir les annules.
    FUNCTION rechercher (p_numchambre IN VARCHAR2 DEFAULT NULL, p_date IN DATE DEFAULT NULL,
                         p_idemploye IN NUMBER DEFAULT NULL, p_etat IN VARCHAR2 DEFAULT NULL,
                         p_inclure_annules IN VARCHAR2 DEFAULT 'N') RETURN SYS_REFCURSOR;

    -- Nombre de nettoyages EFFECTUES (etat TERMINER, non annules), avec filtres facultatifs
    FUNCTION nombre_effectues (p_numchambre IN VARCHAR2 DEFAULT NULL, p_idemploye IN NUMBER DEFAULT NULL,
                               p_du IN DATE DEFAULT NULL, p_au IN DATE DEFAULT NULL) RETURN NUMBER;

    -- Regle "une chambre est nettoyee au moins une fois par date" : chambres sans nettoyage ce jour-la
    FUNCTION chambres_non_nettoyees (p_date IN DATE DEFAULT NULL) RETURN SYS_REFCURSOR;

END PKG_GEST_NETTOYAGE;
/

CREATE OR REPLACE PACKAGE BODY PKG_GEST_NETTOYAGE AS

    -- ===== Outils prives =====

    -- Profil de la session : role et employe du compte connecte (NULL si ce n'est pas un compte de la table)
    PROCEDURE profil_courant (o_role OUT VARCHAR2, o_idemp OUT NUMBER) IS
    BEGIN
        SELECT ROLE, IdEMPLOYE INTO o_role, o_idemp
        FROM UTILISATEUR
        WHERE Login = LOWER(SYS_CONTEXT('USERENV', 'SESSION_USER'));
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            o_role  := NULL;
            o_idemp := NULL;
    END profil_courant;

    -- Refuse l'operation a une femme de chambre (affecter, annuler)
    PROCEDURE interdire_femme_de_chambre IS
        v_role  UTILISATEUR.ROLE%TYPE;
        v_idemp NUMBER;
    BEGIN
        profil_courant(v_role, v_idemp);
        IF v_role = 'FEMME DE CHAMBRE' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_non_autorise);
        END IF;
    END interdire_femme_de_chambre;

    -- Une femme de chambre ne touche qu'a ses propres nettoyages
    PROCEDURE verifier_propriete (p_idemploye_nettoyage IN NUMBER) IS
        v_role  UTILISATEUR.ROLE%TYPE;
        v_idemp NUMBER;
    BEGIN
        profil_courant(v_role, v_idemp);
        IF v_role = 'FEMME DE CHAMBRE' AND v_idemp <> p_idemploye_nettoyage THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_nettoyage_autrui);
        END IF;
    END verifier_propriete;

    -- Employe auquel on restreint une consultation : la femme de chambre elle-meme, sinon le filtre demande
    FUNCTION employe_filtre (p_idemploye IN NUMBER) RETURN NUMBER IS
        v_role  UTILISATEUR.ROLE%TYPE;
        v_idemp NUMBER;
    BEGIN
        profil_courant(v_role, v_idemp);
        IF v_role = 'FEMME DE CHAMBRE' THEN
            RETURN v_idemp;
        END IF;
        RETURN p_idemploye;
    END employe_filtre;

    -- ===== AJOUTER =====
    PROCEDURE affecter (p_numchambre IN VARCHAR2, p_date IN DATE, p_idemploye IN NUMBER,
                        p_periode IN VARCHAR2, p_id OUT NUMBER) IS
        v_chambre CHAMBRE.NumChambre%TYPE := TRIM(p_numchambre);
        v_periode NETTOYAGE.PERIODE%TYPE  := UPPER(TRIM(p_periode));
        v_nb      NUMBER;
        v_id      NUMBER;
    BEGIN
        interdire_femme_de_chambre;

        IF v_chambre IS NULL THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_parametre_obligatoire, 'chambre');
        END IF;
        IF p_date IS NULL THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_parametre_obligatoire, 'date');
        END IF;
        IF p_idemploye IS NULL THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_parametre_obligatoire, 'employe');
        END IF;
        IF v_periode IS NULL OR v_periode NOT IN ('MATIN', 'APRES-MIDI') THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_periode_invalide, p_periode);
        END IF;

        SELECT COUNT(*) INTO v_nb FROM CHAMBRE WHERE NumChambre = v_chambre;
        IF v_nb = 0 THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_chambre_inexistante, v_chambre);
        END IF;

        -- employe en service, date non passee, max 5 chambres par demi-journee : controles par les triggers
        SELECT seq_nettoyage.NEXTVAL INTO v_id FROM DUAL;
        INSERT INTO NETTOYAGE (IdNet, NumChambre, DATE_NETTOYAGE, IdEMPLOYE, PERIODE)
        VALUES (v_id, v_chambre, TRUNC(p_date), p_idemploye, v_periode);

        p_id := v_id;
    EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN   -- index unique partiel uq_net_actif
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_chambre_deja_programmee,
                                     v_chambre, TO_CHAR(p_date, 'DD/MM/YYYY'));
    END affecter;

    -- ===== MODIFIER =====
    PROCEDURE modifier (p_idnet IN NUMBER, p_nombre IN NUMBER DEFAULT NULL,
                        p_etat IN VARCHAR2 DEFAULT NULL, p_observation IN VARCHAR2 DEFAULT NULL) IS
        v_n      NETTOYAGE%ROWTYPE;
        v_role   UTILISATEUR.ROLE%TYPE;
        v_idemp  NUMBER;
        v_etat   NETTOYAGE.EtatNet%TYPE;
        v_nombre NETTOYAGE.NOMBRE_NETTOYAGES%TYPE;
        v_obs    NETTOYAGE.OBSERVATION%TYPE;
    BEGIN
        BEGIN
            SELECT * INTO v_n FROM NETTOYAGE WHERE IdNet = p_idnet FOR UPDATE;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_nettoyage_introuvable, p_idnet);
        END;

        verifier_propriete(v_n.IdEMPLOYE);

        -- la femme de chambre ne modifie que l'etat (tableau 1 du sujet)
        profil_courant(v_role, v_idemp);
        IF v_role = 'FEMME DE CHAMBRE' AND (p_nombre IS NOT NULL OR p_observation IS NOT NULL) THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_non_autorise);
        END IF;

        v_etat := NVL(UPPER(TRIM(p_etat)), v_n.EtatNet);
        IF v_etat NOT IN ('PROGRAMMER', 'ENCOURS', 'TERMINER') THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_etat_invalide, p_etat);
        END IF;

        v_nombre := NVL(p_nombre, v_n.NOMBRE_NETTOYAGES);
        v_obs    := NVL(TRIM(p_observation), v_n.OBSERVATION);

        -- un nettoyage supplementaire exige la raison dans l'observation
        IF v_nombre > 1 AND v_obs IS NULL THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_observation_obligatoire);
        END IF;

        -- jour meme, ordre des etats, nombre qui ne diminue pas, nettoyage annule : controles par le trigger
        UPDATE NETTOYAGE
        SET NOMBRE_NETTOYAGES = v_nombre, EtatNet = v_etat, OBSERVATION = v_obs
        WHERE IdNet = p_idnet;
    END modifier;

    PROCEDURE avancer_etat (p_idnet IN NUMBER) IS
        v_etat  NETTOYAGE.EtatNet%TYPE;
        v_suite NETTOYAGE.EtatNet%TYPE;
    BEGIN
        BEGIN
            SELECT EtatNet INTO v_etat FROM NETTOYAGE WHERE IdNet = p_idnet;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_nettoyage_introuvable, p_idnet);
        END;

        v_suite := CASE v_etat WHEN 'PROGRAMMER' THEN 'ENCOURS' WHEN 'ENCOURS' THEN 'TERMINER' ELSE NULL END;
        IF v_suite IS NULL THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_transition_interdite, v_etat, 'aucun');
        END IF;

        modifier(p_idnet, p_etat => v_suite);
    END avancer_etat;

    -- ===== ANNULER (annulation logique) =====
    PROCEDURE annuler (p_idnet IN NUMBER) IS
    BEGIN
        interdire_femme_de_chambre;
        UPDATE NETTOYAGE SET ANNULE = 'O' WHERE IdNet = p_idnet;   -- le trigger verifie l'etat PROGRAMMER
        IF SQL%ROWCOUNT = 0 THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_nettoyage_introuvable, p_idnet);
        END IF;
    END annuler;

    -- ===== CHERCHER / CONSULTER =====
    FUNCTION rechercher (p_numchambre IN VARCHAR2 DEFAULT NULL, p_date IN DATE DEFAULT NULL,
                         p_idemploye IN NUMBER DEFAULT NULL, p_etat IN VARCHAR2 DEFAULT NULL,
                         p_inclure_annules IN VARCHAR2 DEFAULT 'N') RETURN SYS_REFCURSOR IS
        v_cur SYS_REFCURSOR;
        v_emp NUMBER := employe_filtre(p_idemploye);
    BEGIN
        OPEN v_cur FOR
            SELECT n.IdNet, n.NumChambre, c.TypeChambre, n.DATE_NETTOYAGE, n.PERIODE,
                   n.IdEMPLOYE, e.NomEmp, e.PrenomEmp,
                   n.NOMBRE_NETTOYAGES, n.EtatNet, n.OBSERVATION, n.ANNULE
            FROM NETTOYAGE n
            JOIN CHAMBRE c ON c.NumChambre = n.NumChambre
            JOIN EMPLOYE e ON e.IdEMPLOYE  = n.IdEMPLOYE
            WHERE (p_numchambre IS NULL OR n.NumChambre = TRIM(p_numchambre))
              AND (p_date       IS NULL OR n.DATE_NETTOYAGE = TRUNC(p_date))
              AND (v_emp        IS NULL OR n.IdEMPLOYE = v_emp)
              AND (p_etat       IS NULL OR n.EtatNet = UPPER(TRIM(p_etat)))
              AND (UPPER(p_inclure_annules) = 'O' OR n.ANNULE = 'N')
            ORDER BY n.DATE_NETTOYAGE DESC, n.PERIODE, n.NumChambre;
        RETURN v_cur;
    END rechercher;

    FUNCTION nombre_effectues (p_numchambre IN VARCHAR2 DEFAULT NULL, p_idemploye IN NUMBER DEFAULT NULL,
                               p_du IN DATE DEFAULT NULL, p_au IN DATE DEFAULT NULL) RETURN NUMBER IS
        v_total NUMBER;
        v_emp   NUMBER := employe_filtre(p_idemploye);
    BEGIN
        SELECT NVL(SUM(NOMBRE_NETTOYAGES), 0) INTO v_total
        FROM NETTOYAGE
        WHERE EtatNet = 'TERMINER' AND ANNULE = 'N'
          AND (p_numchambre IS NULL OR NumChambre = TRIM(p_numchambre))
          AND (v_emp        IS NULL OR IdEMPLOYE = v_emp)
          AND (p_du         IS NULL OR DATE_NETTOYAGE >= TRUNC(p_du))
          AND (p_au         IS NULL OR DATE_NETTOYAGE <= TRUNC(p_au));
        RETURN v_total;
    END nombre_effectues;

    FUNCTION chambres_non_nettoyees (p_date IN DATE DEFAULT NULL) RETURN SYS_REFCURSOR IS
        v_cur  SYS_REFCURSOR;
        v_jour DATE := TRUNC(NVL(p_date, SYSDATE));
    BEGIN
        OPEN v_cur FOR
            SELECT c.NumChambre, c.TypeChambre, c.STATUT
            FROM CHAMBRE c
            WHERE NOT EXISTS (SELECT 1 FROM NETTOYAGE n
                              WHERE n.NumChambre = c.NumChambre
                                AND n.DATE_NETTOYAGE = v_jour
                                AND n.ANNULE = 'N')
            ORDER BY c.NumChambre;
        RETURN v_cur;
    END chambres_non_nettoyees;

END PKG_GEST_NETTOYAGE;
/
SHOW ERRORS PACKAGE BODY PKG_GEST_NETTOYAGE
