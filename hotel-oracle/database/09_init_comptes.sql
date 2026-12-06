-- ======================================================================
-- 4) A EXECUTER APRES le package (3_...) et apres le chargement des donnees.
--    Remplace l'ancien bloc qui etait a la fin du fichier du package.
--    Pour chaque ligne de UTILISATEUR : mot de passe = <login>@2026
--    (ex. smejri@2026), hash mis a jour ET vrai compte Oracle cree.
-- ======================================================================
SET SERVEROUTPUT ON
BEGIN
    PKG_GEST_UTILISATEURS.initialiser_comptes_existants;
END;
/

-- Verification : les 15 comptes Oracle doivent apparaitre
SELECT u.Login, u.ROLE,
       CASE WHEN EXISTS (SELECT 1 FROM ALL_USERS a WHERE a.USERNAME = UPPER(u.Login)) THEN 'O' ELSE 'N' END AS COMPTE_ORACLE
FROM UTILISATEUR u ORDER BY u.Login;
