-- ======================================================================
-- 06) Triggers recrees avec PKG_MESSAGES
-- A executer en HOTEL, APRES 02_tables.sql, 03_donnees.sql et 05_pkg_messages.sql.
-- Les 9 triggers sont identiques a ceux de 02_tables.sql : seuls les
-- RAISE_APPLICATION_ERROR sont remplaces par PKG_MESSAGES.raise_error
-- (les codes d'erreur -200xx sont inchanges).
-- ======================================================================

CREATE OR REPLACE TRIGGER trg_employe_format
BEFORE INSERT OR UPDATE OF TelEmp, EmailEmp ON EMPLOYE
FOR EACH ROW
BEGIN
    :NEW.TelEmp   := TRIM(:NEW.TelEmp);
    :NEW.EmailEmp := LOWER(TRIM(:NEW.EmailEmp));

    -- format tunisien : 8 chiffres, +216 optionnel
    IF :NEW.TelEmp IS NOT NULL
       AND NOT REGEXP_LIKE(:NEW.TelEmp, '^(\+216)?[0-9]{8}$') THEN
        PKG_MESSAGES.raise_error(PKG_MESSAGES.c_tel_employe_invalide, :NEW.TelEmp);
    END IF;

    IF :NEW.EmailEmp IS NOT NULL
       AND NOT REGEXP_LIKE(:NEW.EmailEmp,
           '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$') THEN
        PKG_MESSAGES.raise_error(PKG_MESSAGES.c_email_employe_invalide, :NEW.EmailEmp);
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_client_format
BEFORE INSERT OR UPDATE OF TelClt, EmailClt ON CLIENT
FOR EACH ROW
BEGIN
    :NEW.TelClt   := TRIM(:NEW.TelClt);
    :NEW.EmailClt := LOWER(TRIM(:NEW.EmailClt));   -- evite les doublons dus a la casse

    -- format international : + optionnel puis 8 a 15 chiffres (clients etrangers acceptes)
    IF :NEW.TelClt IS NOT NULL
       AND NOT REGEXP_LIKE(:NEW.TelClt, '^\+?[0-9]{8,15}$') THEN
        PKG_MESSAGES.raise_error(PKG_MESSAGES.c_tel_client_invalide, :NEW.TelClt);
    END IF;

    IF :NEW.EmailClt IS NOT NULL
       AND NOT REGEXP_LIKE(:NEW.EmailClt,
           '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$') THEN
        PKG_MESSAGES.raise_error(PKG_MESSAGES.c_email_client_invalide, :NEW.EmailClt);
    END IF;
END;
/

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
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_client_doublon, v_nom);
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_client_doublon;
/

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
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_chambre_inexistante, :NEW.NumChambre);
    END;

    :NEW.DATE_ARRIVEE := TRUNC(:NEW.DATE_ARRIVEE);
    :NEW.DATE_DEPART  := TRUNC(:NEW.DATE_DEPART);

    -- CONDITION : au moins une nuitee
    IF :NEW.DATE_DEPART <= :NEW.DATE_ARRIVEE THEN
        PKG_MESSAGES.raise_error(PKG_MESSAGES.c_une_nuitee);
    END IF;

    -- CONDITION : verifier le nombre de personnes par rapport a la capacite de la chambre
    IF :NEW.NbrPersonne > v_cap THEN
        PKG_MESSAGES.raise_error(PKG_MESSAGES.c_capacite_depassee, :NEW.NumChambre, v_cap);
    END IF;

    IF INSERTING THEN
        -- CONDITION : date d'arrivee superieure ou egale a la date systeme
        IF :NEW.DATE_ARRIVEE < TRUNC(SYSDATE) THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_arrivee_passee);
        END IF;

        -- CONDITION : une reservation est creee a l'etat Confirmee
        IF :NEW.STATUT <> 'CONFIRMEE' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_creation_confirmee);
        END IF;

        -- CONDITION : chambre reservable "sous reserve de son etat" (pas en maintenance)
        IF v_statut = 'MAINTENANCE' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_chambre_maintenance, :NEW.NumChambre);
        END IF;
    ELSE
        -- CONDITION : seule une reservation Confirmee peut evoluer
        --             (Confirmee -> Terminee ou Confirmee -> Annulee, jamais l'inverse)
        IF :OLD.STATUT <> 'CONFIRMEE' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_resa_non_modifiable, :OLD.STATUT);
        END IF;

        -- CONDITION : modification des dates -> la nouvelle arrivee reste >= date systeme
        IF :NEW.DATE_ARRIVEE <> :OLD.DATE_ARRIVEE
           AND :NEW.DATE_ARRIVEE < TRUNC(SYSDATE) THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_arrivee_passee);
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
        PKG_MESSAGES.raise_error(PKG_MESSAGES.c_acompte_superieur, :NEW.MONTANT_Reserv, :NEW.MONTANT_TOTAL);
    END IF;
END;
/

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
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_chambre_reservee);
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_reservation_dispo;
/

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
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_employe_inexistant, :NEW.IdEMPLOYE);
        END;
        IF v_poste <> 'FEMME DE CHAMBRE' OR v_statut <> 'ACTIF' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_affectation_invalide);
        END IF;

        -- CONDITION : on ne programme pas un nettoyage dans le passe
        IF :NEW.DATE_NETTOYAGE < TRUNC(SYSDATE) THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_date_passee);
        END IF;

        -- CONDITION : etats dans l'ordre -> tout nettoyage commence a PROGRAMMER
        IF :NEW.EtatNet <> 'PROGRAMMER' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_etat_initial);
        END IF;
        IF :NEW.ANNULE <> 'N' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_cree_annule);
        END IF;

        -- (la limite de 5 chambres par demi-journee est controlee par trg_nettoyage_max5)

    ELSE  -- UPDATING
        -- CONDITION (Modifier) : seuls le nombre, l'etat et l'observation sont modifiables
        --                        (l'annulation logique passe par ANNULE)
        IF :NEW.IdNet <> :OLD.IdNet OR :NEW.NumChambre <> :OLD.NumChambre
           OR :NEW.DATE_NETTOYAGE <> :OLD.DATE_NETTOYAGE
           OR :NEW.IdEMPLOYE <> :OLD.IdEMPLOYE OR :NEW.PERIODE <> :OLD.PERIODE THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_champs_modifiables);
        END IF;

        -- CONDITION (Annulation) : l'annulation logique est definitive
        IF :OLD.ANNULE = 'O' THEN
            PKG_MESSAGES.raise_error(PKG_MESSAGES.c_nettoyage_annule);
        END IF;

        IF :NEW.ANNULE = 'O' THEN
            -- CONDITION (Annulation) : seulement tant que le nettoyage n'a pas commence
            IF :OLD.EtatNet <> 'PROGRAMMER' THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_annulation_impossible);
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
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_jour_meme);
            END IF;

            -- le nombre de nettoyages ne peut qu'augmenter
            IF :NEW.NOMBRE_NETTOYAGES < :OLD.NOMBRE_NETTOYAGES THEN
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_nombre_diminue);
            END IF;

            -- CONDITION : ordre des etats PROGRAMMER -> ENCOURS -> TERMINER
            --             (ENCOURS -> TERMINER le jour meme : controle ci-dessus)
            IF :NEW.EtatNet <> :OLD.EtatNet THEN
                IF NOT (   (:OLD.EtatNet = 'PROGRAMMER' AND :NEW.EtatNet = 'ENCOURS')
                        OR (:OLD.EtatNet = 'ENCOURS'    AND :NEW.EtatNet = 'TERMINER')) THEN
                    PKG_MESSAGES.raise_error(PKG_MESSAGES.c_transition_interdite, :OLD.EtatNet, :NEW.EtatNet);
                END IF;
            END IF;
        END IF;
    END IF;
END;
/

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
                PKG_MESSAGES.raise_error(PKG_MESSAGES.c_max_5_chambres, v_tab(i).emp);
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END trg_nettoyage_max5;
/

