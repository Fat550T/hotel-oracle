-- ======================================================================
-- TESTS DES PRIVILEGES : chaque bloc se lance avec SA connexion
-- Cree dans SQL Developer une connexion par utilisateur (meme base que HOTEL) :
--   login = smejri / abensalah / njlassi / mgharbi, mot de passe = <login>@2026
-- Les tables sont dans le schema HOTEL : toujours ecrire HOTEL.nom
-- "ATTENDU" = c'est un refus normal, donc une reussite du test.
-- ======================================================================

-- ---------- Connexion smejri (femme de chambre) ----------
SELECT * FROM HOTEL.V_MES_NETTOYAGES;          -- OK : seulement SES nettoyages
SELECT * FROM HOTEL.EMPLOYE;                   -- ATTENDU : ORA-00942 (table inaccessible)
SELECT * FROM HOTEL.CLIENT;                    -- ATTENDU : ORA-00942
DECLARE v_id NUMBER;
BEGIN
    HOTEL.PKG_GEST_NETTOYAGE.affecter('101', SYSDATE + 31, 1, 'MATIN', v_id);
END;
/                                              -- ATTENDU : "Operation non autorisee pour votre profil"
-- (avec un vrai IdNet qui est a elle, le jour meme :)  EXEC HOTEL.PKG_GEST_NETTOYAGE.avancer_etat(<IdNet>);

-- ---------- Connexion abensalah (receptionniste) ----------
SELECT * FROM HOTEL.V_CLIENT_CONSULTATION;     -- OK
SELECT * FROM HOTEL.V_RESERVATION_CONSULTATION;-- OK
SELECT * FROM HOTEL.V_EMPLOYE_PERSONNEL;       -- ATTENDU : ORA-00942
EXEC HOTEL.PKG_GEST_NETTOYAGE.annuler(1);      -- ATTENDU : droits insuffisants (pas de EXECUTE)

-- ---------- Connexion njlassi (chef du personnel) ----------
SELECT * FROM HOTEL.V_EMPLOYE_PERSONNEL;       -- OK (sans salaire)
SELECT * FROM HOTEL.V_HISTORIQUE_RESERVATION;  -- OK
SELECT * FROM HOTEL.EMPLOYE;                   -- ATTENDU : ORA-00942 (le salaire reste cache)
EXEC HOTEL.PKG_GEST_UTILISATEURS.supprimer(1); -- ATTENDU : droits insuffisants

-- ---------- Connexion mgharbi (administrateur) ----------
SELECT * FROM HOTEL.V_UTILISATEUR;             -- OK (sans mot de passe)
SELECT * FROM HOTEL.UTILISATEUR;               -- ATTENDU : ORA-00942
