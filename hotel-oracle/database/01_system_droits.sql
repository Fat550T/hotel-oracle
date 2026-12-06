-- ======================================================================
-- 1) A EXECUTER UNE SEULE FOIS, connectee en SYSTEM
--    (XE 18c/21c : se connecter a la base XEPDB1, pas a XE / CDB$ROOT)
--    Remplacer HOTEL par le nom de TON utilisateur si different.
-- ======================================================================
GRANT CREATE USER, ALTER USER, DROP USER TO HOTEL;
GRANT CREATE ROLE TO HOTEL;
-- WITH ADMIN OPTION : necessaire pour pouvoir donner CREATE SESSION aux roles
GRANT CREATE SESSION TO HOTEL WITH ADMIN OPTION;

-- Seulement si la compilation du package utilisateurs affiche PLS-00201
-- (DBMS_OBFUSCATION_TOOLKIT non accessible) :
-- GRANT EXECUTE ON SYS.DBMS_OBFUSCATION_TOOLKIT TO HOTEL;

-- ----------------------------------------------------------------------
-- ======================================================================
-- 0) A EXECUTER UNE SEULE FOIS, connectee en SYSTEM, dans la MEME base que HOTEL
--    (si tu es en 18c/21c avec XEPDB1, connecte-toi a XEPDB1)
--    Un trigger "ON DATABASE" (connexions) exige ce privilege.
--    Remplace HOTEL par le nom de ton utilisateur si different.
-- ======================================================================
GRANT ADMINISTER DATABASE TRIGGER TO HOTEL;
