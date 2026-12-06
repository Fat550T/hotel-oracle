-- ======================================================================
-- 5) TESTS (a executer en HOTEL)
-- ======================================================================
SET SERVEROUTPUT ON SIZE UNLIMITED

-- ---------- TEST A : la logique du job (tout est annule a la fin par ROLLBACK) ----------
-- On cree une reservation qui arrive AUJOURD'HUI, prix total non paye ('N'),
-- puis on lance la procedure d'annulation automatique.
DECLARE
    v_cur    SYS_REFCURSOR;
    v_ch     CHAMBRE.NumChambre%TYPE;
    v_ty     CHAMBRE.TypeChambre%TYPE;
    v_cap    NUMBER;
    v_px     NUMBER;
    v_pos    CHAMBRE.POSITION_MER%TYPE;
    v_psej   NUMBER;
    v_client NUMBER;
    v_id     NUMBER;
    v_statut RESERVATION.STATUT%TYPE;
BEGIN
    SELECT MIN(IdClt) INTO v_client FROM CLIENT;
    v_cur := PKG_GEST_RESERVATIONS.chambres_disponibles(TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 1);
    FETCH v_cur INTO v_ch, v_ty, v_cap, v_px, v_pos, v_psej;
    CLOSE v_cur;

    PKG_GEST_RESERVATIONS.ajouter(v_client, v_ch, 1, TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 20, 'N', v_id);
    annuler_non_payees;
    SELECT STATUT INTO v_statut FROM RESERVATION WHERE NumReserv = v_id;
    DBMS_OUTPUT.PUT_LINE('A) statut apres annuler_non_payees = ' || v_statut || '  (attendu : ANNULEE)');
    ROLLBACK;
END;
/

-- ---------- TEST B : triggers LDD ----------
-- (les commandes LDD valident automatiquement : ce test laisse des lignes dans AUDIT_LDD, c'est normal)
CREATE TABLE TEST_LDD (id NUMBER);
DROP TABLE TEST_LDD;

-- ATTENDU : erreur "Suppression de la table RESERVATION interdite : table protegee"
DROP TABLE RESERVATION;

-- ATTENDU : 3 evenements recents : CREATE TEST_LDD, DROP TEST_LDD, DROP_REFUSE RESERVATION
SELECT * FROM (SELECT IdJournal, DATE_EVT, UTILISATEUR_ORACLE, EVENEMENT, TYPE_OBJET, NOM_OBJET
               FROM AUDIT_LDD ORDER BY IdJournal DESC) WHERE ROWNUM <= 6;

-- ---------- TEST C : triggers sur les connexions (a faire a la main) ----------
-- 1) Ouvre la connexion SQL Developer "smejri" (mot de passe smejri@2026), puis FERME-la (deconnexion).
-- 2) Essaie la connexion "lbouzid" (lbouzid@2026) : employee INACTIF.
--    ATTENDU : echec avec "Connexion refusee : le compte LBOUZID est desactive (employe inactif)".
-- 3) Reviens en HOTEL et lance :
SELECT IdConnexion, UTILISATEUR_ORACLE, DATE_CONNEXION, DATE_DECONNEXION, MACHINE, RESULTAT
FROM AUDIT_CONNEXION ORDER BY IdConnexion DESC;
-- ATTENDU : une ligne SMEJRI / ACCEPTEE avec DATE_DECONNEXION remplie, et une ligne LBOUZID / REFUSEE.
