-- ======================================================================
-- TEST du package PKG_GEST_RESERVATIONS (a lancer en HOTEL avec F5)
-- Tout est annule a la fin (ROLLBACK). Dates choisies dans 40 a 60 jours : pas de conflit.
-- "ATTENDU" = refus normal = reussite du test. Le mot "PROBLEME" ne doit pas apparaitre.
-- ======================================================================
SET SERVEROUTPUT ON SIZE UNLIMITED
DECLARE
    v_client NUMBER;
    v_cur    SYS_REFCURSOR;
    v_ch     CHAMBRE.NumChambre%TYPE;
    v_ty     CHAMBRE.TypeChambre%TYPE;
    v_cap    NUMBER;
    v_px     NUMBER;
    v_pos    CHAMBRE.POSITION_MER%TYPE;
    v_psej   NUMBER;
    v_d1     DATE := TRUNC(SYSDATE) + 40;
    v_r1     NUMBER;
    v_r2     NUMBER;
    v_remb   NUMBER;
    v_n      NUMBER;
BEGIN
    SELECT MIN(IdClt) INTO v_client FROM CLIENT;

    -- 0) disponibilite : prendre la premiere chambre libre pour 2 personnes
    v_cur := PKG_GEST_RESERVATIONS.chambres_disponibles(v_d1, v_d1 + 3, 2);
    FETCH v_cur INTO v_ch, v_ty, v_cap, v_px, v_pos, v_psej;
    CLOSE v_cur;
    DBMS_OUTPUT.PUT_LINE('0) chambre libre trouvee : ' || v_ch || ' (capacite ' || v_cap || '), client = ' || v_client);

    -- 1) ajouter (frais de reservation payes, prix total deja paye = 'O') : doit reussir + notification
    PKG_GEST_RESERVATIONS.ajouter(v_client, v_ch, 2, v_d1, v_d1 + 3, 50, 'O', v_r1);
    DBMS_OUTPUT.PUT_LINE('1) OK  reservation creee, numero = ' || v_r1);

    -- 2) meme chambre, memes dates : refuse (chambre bloquee)
    BEGIN
        PKG_GEST_RESERVATIONS.ajouter(v_client, v_ch, 2, v_d1, v_d1 + 3, 50, 'N', v_r2);
        DBMS_OUTPUT.PUT_LINE('2) PROBLEME : chevauchement accepte');
    EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('2) ATTENDU : ' || SUBSTR(SQLERRM, 1, 120));
    END;

    -- 3) capacite depassee
    BEGIN
        PKG_GEST_RESERVATIONS.ajouter(v_client, v_ch, v_cap + 1, v_d1 + 20, v_d1 + 22, 50, 'N', v_r2);
        DBMS_OUTPUT.PUT_LINE('3) PROBLEME : capacite depassee acceptee');
    EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('3) ATTENDU : ' || SUBSTR(SQLERRM, 1, 120));
    END;

    -- 4) aucune nuitee
    BEGIN
        PKG_GEST_RESERVATIONS.ajouter(v_client, v_ch, 2, v_d1 + 20, v_d1 + 20, 50, 'N', v_r2);
        DBMS_OUTPUT.PUT_LINE('4) PROBLEME : reservation sans nuitee acceptee');
    EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('4) ATTENDU : ' || SUBSTR(SQLERRM, 1, 120));
    END;

    -- 5) arrivee dans le passe
    BEGIN
        PKG_GEST_RESERVATIONS.ajouter(v_client, v_ch, 2, TRUNC(SYSDATE) - 1, TRUNC(SYSDATE) + 1, 50, 'N', v_r2);
        DBMS_OUTPUT.PUT_LINE('5) PROBLEME : arrivee passee acceptee');
    EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('5) ATTENDU : ' || SUBSTR(SQLERRM, 1, 120));
    END;

    -- 6) client inexistant, puis acompte nul
    BEGIN
        PKG_GEST_RESERVATIONS.ajouter(-1, v_ch, 2, v_d1 + 20, v_d1 + 22, 50, 'N', v_r2);
        DBMS_OUTPUT.PUT_LINE('6) PROBLEME : client inexistant accepte');
    EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('6) ATTENDU : ' || SUBSTR(SQLERRM, 1, 120));
    END;
    BEGIN
        PKG_GEST_RESERVATIONS.ajouter(v_client, v_ch, 2, v_d1 + 20, v_d1 + 22, 0, 'N', v_r2);
        DBMS_OUTPUT.PUT_LINE('6b) PROBLEME : acompte nul accepte');
    EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('6b) ATTENDU : ' || SUBSTR(SQLERRM, 1, 120));
    END;

    -- 7) modifier les dates : OK, nouvelle verification de disponibilite + historique
    PKG_GEST_RESERVATIONS.modifier(v_r1, p_arrivee => v_d1 + 1, p_depart => v_d1 + 4);
    DBMS_OUTPUT.PUT_LINE('7) OK  dates modifiees');

    -- 8) valider alors que l'acompte est deja paye : refuse
    BEGIN
        PKG_GEST_RESERVATIONS.valider(v_r1);
        DBMS_OUTPUT.PUT_LINE('8) PROBLEME : double validation acceptee');
    EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('8) ATTENDU : ' || SUBSTR(SQLERRM, 1, 120));
    END;

    -- 9) rappel : l'arrivee est maintenant dans 41 jours
    v_n := PKG_GEST_RESERVATIONS.envoyer_rappels(41);
    DBMS_OUTPUT.PUT_LINE('9) rappels envoyes = ' || v_n);

    -- 10) annuler : preavis de 41 jours et total paye -> tout le prix total est rembourse
    PKG_GEST_RESERVATIONS.annuler(v_r1, v_remb);
    DBMS_OUTPUT.PUT_LINE('10) OK  annulee, montant rembourse = '  || v_remb);

    -- 11) annuler une reservation deja annulee : refuse
    BEGIN
        PKG_GEST_RESERVATIONS.annuler(v_r1, v_remb);
        DBMS_OUTPUT.PUT_LINE('11) PROBLEME : double annulation acceptee');
    EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE('11) ATTENDU : ' || SUBSTR(SQLERRM, 1, 120));
    END;

    -- 12) la chambre est de nouveau reservable aux memes dates
    PKG_GEST_RESERVATIONS.ajouter(v_client, v_ch, 2, v_d1 + 1, v_d1 + 4, 50, 'N', v_r2);
    DBMS_OUTPUT.PUT_LINE('12) OK  chambre reservee a nouveau apres annulation, numero = ' || v_r2);

    -- 12b) annuler une reservation dont seuls les frais sont payes (preavis >= 2 jours) : frais rembourses
    PKG_GEST_RESERVATIONS.annuler(v_r2, v_remb);
    DBMS_OUTPUT.PUT_LINE('12b) OK  annulee, montant rembourse = ' || v_remb || ' (attendu : 50 = frais de reservation)');

    -- 13) controles : historique (modification + annulation) et notifications (confirmation + rappel + annulation)
    SELECT COUNT(*) INTO v_n FROM MOUVEMENTS_RESERVATION WHERE NumReserv = v_r1;
    DBMS_OUTPUT.PUT_LINE('13) lignes d''historique pour la reservation ' || v_r1 || ' = ' || v_n || ' (attendu : 2)');
    SELECT COUNT(*) INTO v_n FROM NOTIFICATION WHERE NumReserv = v_r1;
    DBMS_OUTPUT.PUT_LINE('13) notifications pour la reservation ' || v_r1 || ' = ' || v_n || ' (attendu : 3)');

    -- 14) recherche par client
    v_cur := PKG_GEST_RESERVATIONS.rechercher(p_idclt => v_client);
    DBMS_OUTPUT.PUT_LINE('14) recherche par client : curseur ouvert');
    CLOSE v_cur;

    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Fin du test : ROLLBACK effectue, rien n''a ete conserve.');
END;
/
