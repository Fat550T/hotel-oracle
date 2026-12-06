-- ======================================================================
-- CAS D'UTILISATION : GESTION DES RESERVATIONS
-- Package PKG_GEST_RESERVATIONS
--
-- Les regles de fond sont deja dans les triggers de la base :
--   trg_reservation_regles (nuitee, capacite, arrivee >= date du jour, statuts, montant total, acompte)
--   trg_reservation_dispo  (chambre bloquee / nouvelle verification si les dates changent)
--   trg_reservation_historique (historique des modifications de dates et des annulations)
--   trg_reservation_statut_chambre (chambre OCCUPEE / DISPONIBLE)
-- Le package ajoute : controles de profil, heures de travail, conditions d'annulation,
-- notifications et recherches. Aucun COMMIT : l'application appelante valide.
--
-- Profil (compte Oracle connecte, via la table UTILISATEUR) :
--   CHEF PERSONNEL  : tout, y compris valider et annuler manuellement
--   RECEPTIONNISTE  : ajouter, modifier, consulter, PENDANT SES HEURES DE TRAVAIL seulement
--   autres roles    : refuses
--   HOTEL (proprietaire du schema) : aucune restriction
--
-- Ordre : 1_Table_Notification -> 2_PKG_MESSAGES_v4 -> CE FICHIER -> 4_Droits -> 5_Test
-- ======================================================================

CREATE OR REPLACE PACKAGE PKG_GEST_RESERVATIONS AS

    -- Conditions d'annulation de l'hotel : si le client previent au moins ce nombre de jours
    -- avant l'arrivee, tout ce qu'il a paye est rembourse ; sinon l'hotel conserve les frais de reservation.
    c_delai_annulation_gratuite CONSTANT NUMBER := 2;

    -- AJOUTER : cree une reservation CONFIRMEE et envoie la notification de confirmation.
    -- Les frais de reservation (p_acompte) sont payes a l'enregistrement : c'est ce qui rend la reservation
    -- CONFIRMEE. p_total_paye = 'O' si le PRIX TOTAL est deja paye, 'N' sinon (cas courant).
    PROCEDURE ajouter (p_idclt IN NUMBER, p_numchambre IN VARCHAR2, p_nbpersonnes IN NUMBER,
                       p_arrivee IN DATE, p_depart IN DATE, p_acompte IN NUMBER,
                       p_total_paye IN VARCHAR2 DEFAULT 'N', p_numreserv OUT NUMBER);

    -- MODIFIER : dates, nombre de personnes (valeurs NULL = inchangees).
    -- Le changement de dates declenche la verification de disponibilite et l'historique (triggers).
    PROCEDURE modifier (p_numreserv IN NUMBER, p_arrivee IN DATE DEFAULT NULL, p_depart IN DATE DEFAULT NULL,
                        p_nbpersonnes IN NUMBER DEFAULT NULL);

    -- VALIDER : enregistre le paiement du PRIX TOTAL (PAYE = 'O'). Chef du personnel seulement.
    PROCEDURE valider (p_numreserv IN NUMBER);

    -- ANNULER (annulation logique : STATUT = ANNULEE). Chef du personnel seulement,
    -- et seulement si le client a prevenu a l'avance (avant le jour d'arrivee).
    -- p_rembourse : montant rendu au client selon les conditions d'annulation.
    PROCEDURE annuler (p_numreserv IN NUMBER, p_rembourse OUT NUMBER);

    -- CHERCHER : par numero, client (id ou nom), chambre, periode et/ou statut (criteres combinables).
    -- Une seule date (p_date_du) = reservations presentes cette nuit-la.
    FUNCTION rechercher (p_numreserv IN NUMBER DEFAULT NULL, p_idclt IN NUMBER DEFAULT NULL,
                         p_nom_client IN VARCHAR2 DEFAULT NULL, p_numchambre IN VARCHAR2 DEFAULT NULL,
                         p_date_du IN DATE DEFAULT NULL, p_date_au IN DATE DEFAULT NULL,
                         p_statut IN VARCHAR2 DEFAULT NULL) RETURN SYS_REFCURSOR;

    -- DISPONIBILITE : chambres libres sur la periode, avec capacite suffisante
    FUNCTION chambres_disponibles (p_arrivee IN DATE, p_depart IN DATE,
                                   p_nbpersonnes IN NUMBER DEFAULT 1) RETURN SYS_REFCURSOR;

    -- RAPPELS : notification de rappel pour les arrivees dans p_jours jours (defaut : demain).
    -- Retourne le nombre de rappels envoyes. Ne renvoie jamais deux fois le meme rappel.
    FUNCTION envoyer_rappels (p_jours IN NUMBER DEFAULT 1) RETURN NUMBER;

END PKG_GEST_RESERVATIONS;
/

CREATE OR REPLACE PACKAGE BODY PKG_GEST_RESERVATIONS AS

    -- ===== Outils prives =====

    -- Role et heures de travail du compte Oracle connecte (NULL si pas un compte de la table)
    PROCEDURE profil_courant (o_role OUT VARCHAR2, o_debut OUT NUMBER, o_fin OUT NUMBER) IS
    BEGIN
        SELECT u.ROLE, e.HEURE_DEBUT, e.HEURE_FIN INTO o_role, o_debut, o_fin
        FROM UTILISATEUR u JOIN EMPLOYE e ON e.IdEMPLOYE = u.IdEMPLOYE
        WHERE u.Login = LOWER(SYS_CONTEXT('USERENV', 'SESSION_USER'));
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            o_role := NULL; o_debut := NULL; o_fin := NULL;
    END profil_courant;

    -- Ajouter / modifier / consulter : chef, ou receptionniste pendant ses heures de travail
    PROCEDURE controler_acces IS
        v_role  UTILISATEUR.ROLE%TYPE;
        v_debut NUMBER;
        v_fin   NUMBER;
        v_heure NUMBER := TO_NUMBER(TO_CHAR(SYSDATE, 'HH24'));
    BEGIN
        profil_courant(v_role, v_debut, v_fin);
        IF v_role IS NULL OR v_role = 'CHEF PERSONNEL' THEN
            RETURN;
        END IF;
        IF v_role = 'RECEPTIONNISTE' THEN
            IF v_debut IS NOT NULL AND (v_heure < v_debut OR v_heure >= v_fin) THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_hors_heures_travail, v_debut, v_fin);
            END IF;
            RETURN;
        END IF;
        PKG_MESSAGES.raise_error(PKG_MESSAGES.c_non_autorise);
    END controler_acces;

    -- Valider / annuler manuellement : chef du personnel seulement
    PROCEDURE exiger_chef IS
        v_role  UTILISATEUR.ROLE%TYPE;
        v_debut NUMBER;
        v_fin   NUMBER;
    BEGIN
        profil_courant(v_role, v_debut, v_fin);
        IF v_role IS NOT NULL AND v_role <> 'CHEF PERSONNEL' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_non_autorise);
        END IF;
    END exiger_chef;

    -- Enregistre une notification pour le client de la reservation et l'affiche
    PROCEDURE notifier (p_numreserv IN NUMBER, p_type IN VARCHAR2) IS
        v_idclt   RESERVATION.IdClt%TYPE;
        v_chambre RESERVATION.NumChambre%TYPE;
        v_arr     RESERVATION.DATE_ARRIVEE%TYPE;
        v_dep     RESERVATION.DATE_DEPART%TYPE;
        v_acompte RESERVATION.MONTANT_Reserv%TYPE;
        v_type    CLIENT.TypeClt%TYPE;
        v_nom     CLIENT.Nomclt%TYPE;
        v_prenom  CLIENT.PremonClt%TYPE;
        v_email   CLIENT.EmailClt%TYPE;
        v_tel     CLIENT.TelClt%TYPE;
        v_nomcomp VARCHAR2(120);
        v_msg     VARCHAR2(1000);
    BEGIN
        SELECT r.IdClt, r.NumChambre, r.DATE_ARRIVEE, r.DATE_DEPART, r.MONTANT_Reserv,
               c.TypeClt, c.Nomclt, c.PremonClt, c.EmailClt, c.TelClt
        INTO v_idclt, v_chambre, v_arr, v_dep, v_acompte, v_type, v_nom, v_prenom, v_email, v_tel
        FROM RESERVATION r JOIN CLIENT c ON c.IdClt = r.IdClt
        WHERE r.NumReserv = p_numreserv;

        v_nomcomp := CASE WHEN v_type = 'MORALE' THEN v_nom ELSE TRIM(v_prenom || ' ' || v_nom) END;

        v_msg := CASE p_type
            WHEN 'CONFIRMATION' THEN PKG_MESSAGES.notif_confirmation(v_nomcomp, p_numreserv, v_chambre, v_arr, v_dep, v_acompte)
            WHEN 'RAPPEL'       THEN PKG_MESSAGES.notif_rappel(v_nomcomp, p_numreserv, v_chambre, v_arr)
            ELSE                     PKG_MESSAGES.notif_annulation(v_nomcomp, p_numreserv, v_chambre, v_arr, v_dep)
        END;

        INSERT INTO NOTIFICATION (IdNotif, NumReserv, IdClt, TypeNotif, Canal, Destinataire, Message)
        VALUES (seq_notification.NEXTVAL, p_numreserv, v_idclt, p_type,
                CASE WHEN v_email IS NOT NULL THEN 'EMAIL' ELSE 'SMS' END,
                NVL(v_email, v_tel), v_msg);

        DBMS_OUTPUT.PUT_LINE('[NOTIFICATION ' || p_type || '] ' || v_msg);
    END notifier;

    -- ===== AJOUTER =====
    PROCEDURE ajouter (p_idclt IN NUMBER, p_numchambre IN VARCHAR2, p_nbpersonnes IN NUMBER,
                       p_arrivee IN DATE, p_depart IN DATE, p_acompte IN NUMBER,
                       p_total_paye IN VARCHAR2 DEFAULT 'N', p_numreserv OUT NUMBER) IS
        v_chambre CHAMBRE.NumChambre%TYPE := TRIM(p_numchambre);
        v_arr     DATE := TRUNC(p_arrivee);
        v_dep     DATE := TRUNC(p_depart);
        v_recu    VARCHAR2(1) := UPPER(NVL(TRIM(p_total_paye), 'N'));
        v_prix    CHAMBRE.PRIX_NUIT%TYPE;
        v_nb      NUMBER;
        v_id      NUMBER;
    BEGIN
        controler_acces;

        IF p_idclt IS NULL THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_parametre_obligatoire, 'client');
        END IF;
        IF v_chambre IS NULL THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_parametre_obligatoire, 'chambre');
        END IF;
        IF v_arr IS NULL OR v_dep IS NULL THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_parametre_obligatoire, 'dates');
        END IF;
        IF p_nbpersonnes IS NULL OR p_nbpersonnes < 1 THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_parametre_obligatoire, 'nombre de personnes');
        END IF;
        IF v_recu NOT IN ('O', 'N') THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_parametre_obligatoire, 'total_paye (O ou N)');
        END IF;
        IF p_acompte IS NULL OR p_acompte <= 0 THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_acompte_invalide);
        END IF;

        SELECT COUNT(*) INTO v_nb FROM CLIENT WHERE IdClt = p_idclt;
        IF v_nb = 0 THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_client_inexistant, p_idclt);
        END IF;

        BEGIN
            SELECT PRIX_NUIT INTO v_prix FROM CHAMBRE WHERE NumChambre = v_chambre;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_chambre_inexistante, v_chambre);
        END;

        IF v_dep <= v_arr THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_une_nuitee);
        END IF;

        -- capacite, arrivee >= date du jour, disponibilite, acompte <= total : controles par les triggers
        SELECT seq_reservation.NEXTVAL INTO v_id FROM DUAL;
        INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART,
                                 MONTANT_TOTAL, MONTANT_Reserv, PAYE)
        VALUES (v_id, p_idclt, v_chambre, p_nbpersonnes, v_arr, v_dep,
                (v_dep - v_arr) * v_prix, p_acompte, v_recu);

        notifier(v_id, 'CONFIRMATION');
        p_numreserv := v_id;
    END ajouter;

    -- ===== MODIFIER =====
    PROCEDURE modifier (p_numreserv IN NUMBER, p_arrivee IN DATE DEFAULT NULL, p_depart IN DATE DEFAULT NULL,
                        p_nbpersonnes IN NUMBER DEFAULT NULL) IS
        v_r RESERVATION%ROWTYPE;
    BEGIN
        controler_acces;

        BEGIN
            SELECT * INTO v_r FROM RESERVATION WHERE NumReserv = p_numreserv FOR UPDATE;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_reservation_introuvable, p_numreserv);
        END;

        IF v_r.STATUT <> 'CONFIRMEE' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_resa_non_modifiable, v_r.STATUT);
        END IF;

        IF p_nbpersonnes IS NOT NULL AND p_nbpersonnes < 1 THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_parametre_obligatoire, 'nombre de personnes');
        END IF;

        -- les triggers verifient : nouvelle disponibilite, capacite, arrivee >= date du jour,
        -- recalcul du montant total et historique des modifications de dates
        UPDATE RESERVATION
        SET DATE_ARRIVEE   = TRUNC(NVL(p_arrivee, v_r.DATE_ARRIVEE)),
            DATE_DEPART    = TRUNC(NVL(p_depart,  v_r.DATE_DEPART)),
            NbrPersonne    = NVL(p_nbpersonnes, v_r.NbrPersonne)
        WHERE NumReserv = p_numreserv;
    END modifier;

    -- ===== VALIDER (enregistrement du paiement du prix total) =====
    PROCEDURE valider (p_numreserv IN NUMBER) IS
        v_statut RESERVATION.STATUT%TYPE;
        v_paye   RESERVATION.PAYE%TYPE;
    BEGIN
        exiger_chef;

        BEGIN
            SELECT STATUT, PAYE INTO v_statut, v_paye FROM RESERVATION WHERE NumReserv = p_numreserv;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_reservation_introuvable, p_numreserv);
        END;

        IF v_statut <> 'CONFIRMEE' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_resa_non_modifiable, v_statut);
        END IF;
        IF v_paye = 'O' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_deja_paye, p_numreserv);
        END IF;

        UPDATE RESERVATION SET PAYE = 'O' WHERE NumReserv = p_numreserv;
    END valider;

    -- ===== ANNULER (annulation logique) =====
    PROCEDURE annuler (p_numreserv IN NUMBER, p_rembourse OUT NUMBER) IS
        v_r RESERVATION%ROWTYPE;
    BEGIN
        exiger_chef;

        BEGIN
            SELECT * INTO v_r FROM RESERVATION WHERE NumReserv = p_numreserv FOR UPDATE;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_reservation_introuvable, p_numreserv);
        END;

        IF v_r.STATUT <> 'CONFIRMEE' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_resa_non_modifiable, v_r.STATUT);
        END IF;

        -- annulation manuelle = le client a informe l'hotel a l'avance (avant le jour d'arrivee)
        IF v_r.DATE_ARRIVEE <= TRUNC(SYSDATE) THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_annulation_tardive);
        END IF;

        -- conditions d'annulation de l'hotel (les frais de reservation sont deja payes) :
        --   preavis >= 2 jours : tout ce qui a ete paye est rembourse
        --   preavis <  2 jours : les frais de reservation sont conserves, le reste est rembourse
        IF v_r.DATE_ARRIVEE - TRUNC(SYSDATE) >= c_delai_annulation_gratuite THEN
            p_rembourse := CASE WHEN v_r.PAYE = 'O' THEN v_r.MONTANT_TOTAL ELSE v_r.MONTANT_Reserv END;
        ELSE
            p_rembourse := CASE WHEN v_r.PAYE = 'O' THEN v_r.MONTANT_TOTAL - v_r.MONTANT_Reserv ELSE 0 END;
        END IF;

        -- l'historique est ecrit par le trigger ; la chambre redevient reservable (seules les CONFIRMEE bloquent)
        UPDATE RESERVATION SET STATUT = 'ANNULEE' WHERE NumReserv = p_numreserv;

        notifier(p_numreserv, 'ANNULATION');
    END annuler;

    -- ===== CHERCHER =====
    FUNCTION rechercher (p_numreserv IN NUMBER DEFAULT NULL, p_idclt IN NUMBER DEFAULT NULL,
                         p_nom_client IN VARCHAR2 DEFAULT NULL, p_numchambre IN VARCHAR2 DEFAULT NULL,
                         p_date_du IN DATE DEFAULT NULL, p_date_au IN DATE DEFAULT NULL,
                         p_statut IN VARCHAR2 DEFAULT NULL) RETURN SYS_REFCURSOR IS
        v_cur SYS_REFCURSOR;
        v_du  DATE := TRUNC(NVL(p_date_du, p_date_au));
        v_au  DATE := TRUNC(NVL(p_date_au, p_date_du));
    BEGIN
        controler_acces;
        OPEN v_cur FOR
            SELECT r.NumReserv, r.IdClt, c.Nomclt, c.PremonClt, r.NumChambre, r.NbrPersonne,
                   r.DATE_ARRIVEE, r.DATE_DEPART, r.STATUT, r.MONTANT_TOTAL, r.MONTANT_Reserv, r.PAYE
            FROM RESERVATION r JOIN CLIENT c ON c.IdClt = r.IdClt
            WHERE (p_numreserv  IS NULL OR r.NumReserv  = p_numreserv)
              AND (p_idclt      IS NULL OR r.IdClt      = p_idclt)
              AND (p_nom_client IS NULL OR UPPER(c.Nomclt)    LIKE '%' || UPPER(TRIM(p_nom_client)) || '%'
                                        OR UPPER(c.PremonClt) LIKE '%' || UPPER(TRIM(p_nom_client)) || '%')
              AND (p_numchambre IS NULL OR r.NumChambre = TRIM(p_numchambre))
              AND (v_du         IS NULL OR (r.DATE_ARRIVEE <= v_au AND r.DATE_DEPART > v_du))
              AND (p_statut     IS NULL OR r.STATUT = UPPER(TRIM(p_statut)))
            ORDER BY r.DATE_ARRIVEE DESC, r.NumReserv DESC;
        RETURN v_cur;
    END rechercher;

    -- ===== DISPONIBILITE =====
    FUNCTION chambres_disponibles (p_arrivee IN DATE, p_depart IN DATE,
                                   p_nbpersonnes IN NUMBER DEFAULT 1) RETURN SYS_REFCURSOR IS
        v_cur SYS_REFCURSOR;
        v_arr DATE := TRUNC(p_arrivee);
        v_dep DATE := TRUNC(p_depart);
    BEGIN
        controler_acces;
        IF v_arr IS NULL OR v_dep IS NULL OR v_dep <= v_arr THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_une_nuitee);
        END IF;
        OPEN v_cur FOR
            SELECT c.NumChambre, c.TypeChambre, c.CAPACITE, c.PRIX_NUIT, c.POSITION_MER,
                   (v_dep - v_arr) * c.PRIX_NUIT AS PRIX_SEJOUR
            FROM CHAMBRE c
            WHERE c.CAPACITE >= NVL(p_nbpersonnes, 1)
              AND c.STATUT <> 'MAINTENANCE'
              AND NOT EXISTS (SELECT 1 FROM RESERVATION r
                              WHERE r.NumChambre = c.NumChambre
                                AND r.STATUT = 'CONFIRMEE'
                                AND r.DATE_ARRIVEE < v_dep
                                AND r.DATE_DEPART  > v_arr)
            ORDER BY c.PRIX_NUIT, c.NumChambre;
        RETURN v_cur;
    END chambres_disponibles;

    -- ===== RAPPELS =====
    FUNCTION envoyer_rappels (p_jours IN NUMBER DEFAULT 1) RETURN NUMBER IS
        v_nb NUMBER := 0;
    BEGIN
        FOR rs IN (SELECT x.NumReserv FROM RESERVATION x
                   WHERE x.STATUT = 'CONFIRMEE'
                     AND x.DATE_ARRIVEE = TRUNC(SYSDATE) + NVL(p_jours, 1)
                     AND NOT EXISTS (SELECT 1 FROM NOTIFICATION n
                                     WHERE n.NumReserv = x.NumReserv AND n.TypeNotif = 'RAPPEL')) LOOP
            notifier(rs.NumReserv, 'RAPPEL');
            v_nb := v_nb + 1;
        END LOOP;
        RETURN v_nb;
    END envoyer_rappels;

END PKG_GEST_RESERVATIONS;
/
SHOW ERRORS PACKAGE BODY PKG_GEST_RESERVATIONS
