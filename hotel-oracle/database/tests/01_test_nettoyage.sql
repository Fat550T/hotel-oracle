-- ======================================================================
-- TEST du package PKG_GEST_NETTOYAGE (a lancer en HOTEL avec F5)
-- Tout est annule a la fin (ROLLBACK) : la base n'est pas modifiee.
-- La date choisie est dans 30 jours : aucun conflit avec les donnees existantes.
-- Les erreurs affichees marquees "ATTENDU" sont des REUSSITES du test.
-- ======================================================================
SET SERVEROUTPUT ON
DECLARE
    v_ch   CHAMBRE.NumChambre%TYPE;
    v_fe   EMPLOYE.IdEMPLOYE%TYPE;
    v_date DATE := TRUNC(SYSDATE) + 30;
    v_id   NUMBER;
    v_id2  NUMBER;
    v_cur  SYS_REFCURSOR;
    v_nb   NUMBER := 0;
    v_i    NETTOYAGE.IdNet%TYPE;
    v_c    NETTOYAGE.NumChambre%TYPE;
    v_d    DATE;
    v_p    NETTOYAGE.PERIODE%TYPE;
    v_ie   NUMBER;
    v_nom  EMPLOYE.NomEmp%TYPE;
    v_pre  EMPLOYE.PrenomEmp%TYPE;
    v_nbn  NUMBER;
    v_et   NETTOYAGE.EtatNet%TYPE;
    v_obs  NETTOYAGE.OBSERVATION%TYPE;
    v_an   CHAR(1);
    v_tc   CHAMBRE.TypeChambre%TYPE;
BEGIN
    SELECT MIN(NumChambre) INTO v_ch FROM CHAMBRE WHERE STATUT <> 'MAINTENANCE';
    SELECT MIN(IdEMPLOYE)  INTO v_fe FROM EMPLOYE WHERE POSTE = 'FEMME DE CHAMBRE' AND STATUT = 'ACTIF';
    DBMS_OUTPUT.PUT_LINE('Chambre test = ' || v_ch || ', femme de chambre = ' || v_fe || ', date = ' || TO_CHAR(v_date, 'DD/MM/YYYY'));

    -- 1) affecter : doit reussir
    PKG_GEST_NETTOYAGE.affecter(v_ch, v_date, v_fe, 'MATIN', v_id);
    DBMS_OUTPUT.PUT_LINE('1) OK  nettoyage cree, id = ' || v_id);

    -- 2) deuxieme affectation de la meme chambre le meme jour : refusee
    BEGIN
        PKG_GEST_NETTOYAGE.affecter(v_ch, v_date, v_fe, 'APRES-MIDI', v_id2);
        DBMS_OUTPUT.PUT_LINE('2) PROBLEME : le doublon a ete accepte');
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('2) ATTENDU : ' || SQLERRM);
    END;

    -- 3) periode invalide : refusee
    BEGIN
        PKG_GEST_NETTOYAGE.affecter(v_ch, v_date + 1, v_fe, 'SOIR', v_id2);
        DBMS_OUTPUT.PUT_LINE('3) PROBLEME : periode invalide acceptee');
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('3) ATTENDU : ' || SQLERRM);
    END;

    -- 4) changer l'etat alors que la date n'est pas aujourd'hui : refuse (jour meme seulement)
    BEGIN
        PKG_GEST_NETTOYAGE.avancer_etat(v_id);
        DBMS_OUTPUT.PUT_LINE('4) PROBLEME : etat modifie un autre jour');
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('4) ATTENDU : ' || SQLERRM);
    END;

    -- 5) nombre > 1 sans observation : refuse
    BEGIN
        PKG_GEST_NETTOYAGE.modifier(v_id, p_nombre => 2);
        DBMS_OUTPUT.PUT_LINE('5) PROBLEME : nombre 2 sans observation accepte');
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('5) ATTENDU : ' || SQLERRM);
    END;

    -- 6) recherche par chambre et date
    v_cur := PKG_GEST_NETTOYAGE.rechercher(p_numchambre => v_ch, p_date => v_date);
    LOOP
        FETCH v_cur INTO v_i, v_c, v_tc, v_d, v_p, v_ie, v_nom, v_pre, v_nbn, v_et, v_obs, v_an;
        EXIT WHEN v_cur%NOTFOUND;
        v_nb := v_nb + 1;
        DBMS_OUTPUT.PUT_LINE('6) trouve : id ' || v_i || ', chambre ' || v_c || ', ' || v_nom || ' ' || v_pre || ', etat ' || v_et);
    END LOOP;
    CLOSE v_cur;

    -- 7) annulation logique : reussit (etat PROGRAMMER), puis une 2e annulation est refusee
    PKG_GEST_NETTOYAGE.annuler(v_id);
    DBMS_OUTPUT.PUT_LINE('7) OK  nettoyage annule logiquement');
    BEGIN
        PKG_GEST_NETTOYAGE.annuler(v_id);
        DBMS_OUTPUT.PUT_LINE('7b) PROBLEME : double annulation acceptee');
    EXCEPTION WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('7b) ATTENDU : ' || SQLERRM);
    END;

    -- 8) apres annulation, la chambre peut etre reprogrammee le meme jour
    PKG_GEST_NETTOYAGE.affecter(v_ch, v_date, v_fe, 'MATIN', v_id2);
    DBMS_OUTPUT.PUT_LINE('8) OK  chambre reprogrammee apres annulation, id = ' || v_id2);

    -- 9) nombre de nettoyages effectues (tous les TERMINER non annules)
    DBMS_OUTPUT.PUT_LINE('9) nombre de nettoyages effectues = ' || PKG_GEST_NETTOYAGE.nombre_effectues);

    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Fin du test : ROLLBACK effectue, rien n''a ete conserve.');
END;
/
