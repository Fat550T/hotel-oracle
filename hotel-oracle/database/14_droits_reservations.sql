-- ======================================================================
-- Droits sur le package Reservations (a executer en HOTEL, apres le package)
-- Le package lui-meme refuse les autres roles et applique les heures de travail du receptionniste ;
-- seul le chef du personnel peut valider / annuler manuellement (controle dans le package).
-- ======================================================================
GRANT EXECUTE ON PKG_GEST_RESERVATIONS TO ROLE_CHEF_PERSONNEL;
GRANT EXECUTE ON PKG_GEST_RESERVATIONS TO ROLE_RECEPTIONNISTE;
