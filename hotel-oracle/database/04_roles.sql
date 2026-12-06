-- ======================================================================
-- 2a) A EXECUTER connectee en HOTEL (ton schema), avant le package
--     Cree les 4 roles Oracle (colonnes du tableau 1 du sujet).
--     Les droits sur les tables/vues (GRANT SELECT...) viendront dans
--     la partie "Gestion des privileges".
--     Si tu avais cree d'autres roles de test (ROLE_ADMIN...), supprime-les.
-- ======================================================================
BEGIN
    FOR r IN (SELECT column_value AS nom FROM TABLE(SYS.ODCIVARCHAR2LIST(
                'ROLE_ADMINISTRATEUR','ROLE_RECEPTIONNISTE','ROLE_CHEF_PERSONNEL','ROLE_FEMME_DE_CHAMBRE'))) LOOP
        BEGIN
            EXECUTE IMMEDIATE 'CREATE ROLE ' || r.nom;
        EXCEPTION
            WHEN OTHERS THEN
                IF SQLCODE <> -1921 THEN RAISE; END IF;   -- -1921 : le role existe deja
        END;
        EXECUTE IMMEDIATE 'GRANT CREATE SESSION TO ' || r.nom;   -- pour pouvoir se connecter
    END LOOP;
END;
/
