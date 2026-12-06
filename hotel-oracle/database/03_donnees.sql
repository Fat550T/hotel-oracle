-- ======================================================================
-- JEUX DE DONNEES - Projet SGBD Hotel (partie 1)
-- Executer EN UNE FOIS avec F5 (Run Script) dans SQL Developer.
-- Les dates sont relatives a SYSDATE : le script reste valable quel que soit le jour d'execution.
-- ======================================================================

-- ----------------------------------------------------------------------
-- 0. Preparation : tables vides, sequences remises a 1, job desactive
-- ----------------------------------------------------------------------
BEGIN
    DBMS_SCHEDULER.DISABLE('JOB_MAJ_RESERVATIONS', TRUE);   -- evite l'annulation automatique pendant le chargement
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
ALTER TRIGGER trg_reservation_regles ENABLE;

DELETE FROM MOUVEMENTS_RESERVATION;
DELETE FROM RESERVATION;
DELETE FROM NETTOYAGE;
DELETE FROM UTILISATEUR;
DELETE FROM CHAMBRE_EQUIPEMENT;
DELETE FROM EQUIPEMENT;
DELETE FROM CHAMBRE;
DELETE FROM CLIENT;
DELETE FROM EMPLOYE;
COMMIT;

DROP SEQUENCE seq_employe;
CREATE SEQUENCE seq_employe START WITH 1 INCREMENT BY 1 NOCACHE;
DROP SEQUENCE seq_utilisateur;
CREATE SEQUENCE seq_utilisateur START WITH 1 INCREMENT BY 1 NOCACHE;
DROP SEQUENCE seq_client;
CREATE SEQUENCE seq_client START WITH 1 INCREMENT BY 1 NOCACHE;
DROP SEQUENCE seq_equipement;
CREATE SEQUENCE seq_equipement START WITH 1 INCREMENT BY 1 NOCACHE;
DROP SEQUENCE seq_reservation;
CREATE SEQUENCE seq_reservation START WITH 1 INCREMENT BY 1 NOCACHE;
DROP SEQUENCE seq_mouvement;
CREATE SEQUENCE seq_mouvement START WITH 1 INCREMENT BY 1 NOCACHE;
DROP SEQUENCE seq_nettoyage;
CREATE SEQUENCE seq_nettoyage START WITH 1 INCREMENT BY 1 NOCACHE;

-- ----------------------------------------------------------------------
-- 1. EMPLOYE (15) : ids 1 admin, 2 chef, 3-5 receptionnistes, 6-15 femmes de chambre
-- ----------------------------------------------------------------------
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Gharbi', 'Mohamed', '98111222', 'mohamed.gharbi@hotel.tn', 'ADMINISTRATEUR', DATE '2018-02-01', 3200, 'ACTIF', NULL, NULL);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Jlassi', 'Nadia', '+21698123456', 'nadia.jlassi@hotel.tn', 'CHEF PERSONNEL', DATE '2019-05-15', 2400, 'ACTIF', 8, 17);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Ben Salah', 'Amira', '20123456', 'amira.bensalah@hotel.tn', 'RECEPTIONNISTE', DATE '2020-09-01', 1500, 'ACTIF', 8, 16);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Trabelsi', 'Walid', '21987654', 'walid.trabelsi@hotel.tn', 'RECEPTIONNISTE', DATE '2021-03-10', 1450, 'ACTIF', 16, 24);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Mansouri', 'Hedi', '22456789', 'hedi.mansouri@hotel.tn', 'RECEPTIONNISTE', DATE '2022-06-20', 1400, 'ACTIF', 0, 8);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Mejri', 'Salma', '22111222', 'salma.mejri@hotel.tn', 'FEMME DE CHAMBRE', DATE '2019-07-01', 950, 'ACTIF', 7, 15);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Haddad', 'Rim', '55333444', 'rim.haddad@hotel.tn', 'FEMME DE CHAMBRE', DATE '2019-07-01', 950, 'ACTIF', 7, 15);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Ayari', 'Sonia', '53222111', 'sonia.ayari@hotel.tn', 'FEMME DE CHAMBRE', DATE '2020-04-12', 930, 'ACTIF', 7, 15);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Chaabane', 'Imen', '29333444', 'imen.chaabane@hotel.tn', 'FEMME DE CHAMBRE', DATE '2020-04-12', 930, 'ACTIF', 12, 20);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Dridi', 'Hajer', '24555666', 'hajer.dridi@hotel.tn', 'FEMME DE CHAMBRE', DATE '2021-01-18', 920, 'ACTIF', 12, 20);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Kacem', 'Mouna', '97666777', 'mouna.kacem@hotel.tn', 'FEMME DE CHAMBRE', DATE '2021-08-02', 920, 'ACTIF', 12, 20);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Zouari', 'Faten', '50777888', 'faten.zouari@hotel.tn', 'FEMME DE CHAMBRE', DATE '2022-02-14', 900, 'ACTIF', 7, 15);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Baccouche', 'Olfa', '52888999', 'olfa.baccouche@hotel.tn', 'FEMME DE CHAMBRE', DATE '2022-11-07', 900, 'ACTIF', 7, 15);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Sassi', 'Rania', '99121212', 'rania.sassi@hotel.tn', 'FEMME DE CHAMBRE', DATE '2023-05-22', 900, 'ACTIF', 12, 20);
INSERT INTO EMPLOYE (IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT, HEURE_DEBUT, HEURE_FIN)
VALUES (seq_employe.NEXTVAL, 'Bouzid', 'Leila', '27343434', 'leila.bouzid@hotel.tn', 'FEMME DE CHAMBRE', DATE '2018-10-03', 940, 'INACTIF', NULL, NULL);

-- ----------------------------------------------------------------------
-- 2. UTILISATEUR (15) : un compte par employe, role = poste
--    Mot de passe : valeur provisoire (le hachage sera fait par le package de gestion des utilisateurs)
-- ----------------------------------------------------------------------
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 1,  'mgharbi',   'MDP_PROVISOIRE_mgharbi',   'ADMINISTRATEUR');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 2,  'njlassi',   'MDP_PROVISOIRE_njlassi',   'CHEF PERSONNEL');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 3,  'abensalah', 'MDP_PROVISOIRE_abensalah', 'RECEPTIONNISTE');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 4,  'wtrabelsi', 'MDP_PROVISOIRE_wtrabelsi', 'RECEPTIONNISTE');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 5,  'hmansouri', 'MDP_PROVISOIRE_hmansouri', 'RECEPTIONNISTE');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 6,  'smejri',    'MDP_PROVISOIRE_smejri',    'FEMME DE CHAMBRE');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 7,  'rhaddad',   'MDP_PROVISOIRE_rhaddad',   'FEMME DE CHAMBRE');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 8,  'sayari',    'MDP_PROVISOIRE_sayari',    'FEMME DE CHAMBRE');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 9,  'ichaabane', 'MDP_PROVISOIRE_ichaabane', 'FEMME DE CHAMBRE');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 10, 'hdridi',    'MDP_PROVISOIRE_hdridi',    'FEMME DE CHAMBRE');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 11, 'mkacem',    'MDP_PROVISOIRE_mkacem',    'FEMME DE CHAMBRE');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 12, 'fzouari',   'MDP_PROVISOIRE_fzouari',   'FEMME DE CHAMBRE');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 13, 'obaccouche','MDP_PROVISOIRE_obaccouche','FEMME DE CHAMBRE');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 14, 'rsassi',    'MDP_PROVISOIRE_rsassi',    'FEMME DE CHAMBRE');
INSERT INTO UTILISATEUR (IdUTILISATEUR, IdEMPLOYE, Login, MOT_DE_PASSE, ROLE) VALUES (seq_utilisateur.NEXTVAL, 15, 'lbouzid',   'MDP_PROVISOIRE_lbouzid',   'FEMME DE CHAMBRE');

-- ----------------------------------------------------------------------
-- 3. CLIENT (15) : 12 personnes physiques (dont etrangers) + 3 personnes morales
-- ----------------------------------------------------------------------
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'PHYSIQUE', 'Trabelsi',  'Karim',   '+33612345678',  'karim.trabelsi@mail.com');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'PHYSIQUE', 'Ben Youssef','Sarra',  '98765432',      'sarra.benyoussef@gmail.com');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'PHYSIQUE', 'Gharbi',    'Sami',    '55123789',      'sami.gharbi@yahoo.fr');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'PHYSIQUE', 'Dupont',    'Claire',  '+33698765432',  'claire.dupont@orange.fr');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'PHYSIQUE', 'Mueller',   'Hans',    '+4915112345678','hans.mueller@web.de');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'PHYSIQUE', 'Bouaziz',   'Yassine', '20456789',      'yassine.bouaziz@mail.com');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'PHYSIQUE', 'Hamdi',     'Ines',    '29876543',      'ines.hamdi@gmail.com');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'PHYSIQUE', 'Smith',     'John',    '+447911123456', 'john.smith@mail.co.uk');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'PHYSIQUE', 'Alaoui',    'Youssef', '+212661234567', 'youssef.alaoui@gmail.com');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'PHYSIQUE', 'Romdhane',  'Meriem',  '53112233',      'meriem.romdhane@hotmail.com');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'PHYSIQUE', 'Rossi',     'Marco',   '+393331234567', 'marco.rossi@libero.it');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'PHYSIQUE', 'Jebali',    'Amine',   '97456123',      'amine.jebali@mail.com');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'MORALE',   'Tunisie Voyages SARL',  NULL, '71234567', 'contact@tunisievoyages.tn');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'MORALE',   'Sahara Events',         NULL, '71987654', 'reservation@saharaevents.tn');
INSERT INTO CLIENT (IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt) VALUES (seq_client.NEXTVAL, 'MORALE',   'Banque Mediterranee SA',NULL, '71555666', 'events@banquemed.tn');

-- ----------------------------------------------------------------------
-- 4. EQUIPEMENT (15)
-- ----------------------------------------------------------------------
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Climatisation');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Wifi');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Television');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Minibar');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Coffre-fort');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Balcon');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Terrasse privee');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Seche-cheveux');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Telephone');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Baignoire');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Douche');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Machine a cafe');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Bureau de travail');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Lit bebe');
INSERT INTO EQUIPEMENT VALUES (seq_equipement.NEXTVAL, 'Jacuzzi');

-- ----------------------------------------------------------------------
-- 5. CHAMBRE (15) : 3 etages, positions et types varies
-- ----------------------------------------------------------------------
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('101', 'SIMPLE',    1,  95, 'COTE JARDIN');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('102', 'SIMPLE',    1,  95, 'COTE PISCINE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('103', 'DOUBLE',    2, 150, 'VUE LATERALE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('104', 'DOUBLE',    2, 150, 'COTE JARDIN');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('105', 'TWIN',      2, 145, 'COTE PISCINE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('201', 'DOUBLE',    2, 180, 'FACE MER');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('202', 'DOUBLE',    2, 180, 'FACE MER');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('203', 'TWIN',      2, 170, 'VUE LATERALE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('204', 'FAMILIALE', 4, 260, 'FACE MER');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('205', 'FAMILIALE', 5, 280, 'VUE LATERALE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('301', 'SUITE',     3, 420, 'FACE MER');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('302', 'SUITE',     4, 480, 'FACE MER');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('303', 'DOUBLE',    2, 200, 'FACE MER');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('304', 'FAMILIALE', 4, 300, 'FACE MER');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, PRIX_NUIT, POSITION_MER) VALUES ('305', 'SUITE',     2, 550, 'FACE MER');

-- ----------------------------------------------------------------------
-- 6. CHAMBRE_EQUIPEMENT : equipements de chaque chambre, selon son type et sa position
-- ----------------------------------------------------------------------
-- socle commun a toutes les chambres
INSERT INTO CHAMBRE_EQUIPEMENT SELECT c.NumChambre, e.IdEquip FROM CHAMBRE c, EQUIPEMENT e
WHERE e.LibelleEquip IN ('Climatisation','Wifi','Television','Telephone','Douche');
-- chambres doubles et superieures
INSERT INTO CHAMBRE_EQUIPEMENT SELECT c.NumChambre, e.IdEquip FROM CHAMBRE c, EQUIPEMENT e
WHERE c.TypeChambre IN ('DOUBLE','TWIN','FAMILIALE','SUITE') AND e.LibelleEquip IN ('Minibar','Coffre-fort','Seche-cheveux');
-- balcon : chambres face a la mer
INSERT INTO CHAMBRE_EQUIPEMENT SELECT c.NumChambre, e.IdEquip FROM CHAMBRE c, EQUIPEMENT e
WHERE c.POSITION_MER = 'FACE MER' AND e.LibelleEquip = 'Balcon';
-- familiales et suites
INSERT INTO CHAMBRE_EQUIPEMENT SELECT c.NumChambre, e.IdEquip FROM CHAMBRE c, EQUIPEMENT e
WHERE c.TypeChambre IN ('FAMILIALE','SUITE') AND e.LibelleEquip = 'Baignoire';
INSERT INTO CHAMBRE_EQUIPEMENT SELECT c.NumChambre, e.IdEquip FROM CHAMBRE c, EQUIPEMENT e
WHERE c.TypeChambre = 'FAMILIALE' AND e.LibelleEquip = 'Lit bebe';
-- suites
INSERT INTO CHAMBRE_EQUIPEMENT SELECT c.NumChambre, e.IdEquip FROM CHAMBRE c, EQUIPEMENT e
WHERE c.TypeChambre = 'SUITE' AND e.LibelleEquip IN ('Terrasse privee','Jacuzzi','Bureau de travail');
-- machine a cafe : suites et deux chambres face a la mer
INSERT INTO CHAMBRE_EQUIPEMENT SELECT c.NumChambre, e.IdEquip FROM CHAMBRE c, EQUIPEMENT e
WHERE (c.TypeChambre = 'SUITE' OR c.NumChambre IN ('201','202')) AND e.LibelleEquip = 'Machine a cafe';

-- ----------------------------------------------------------------------
-- 7. RESERVATION
--    7a. Sejours passes TERMINEE (le trigger de regles est desactive le temps de l'insertion :
--        il interdit les dates passees, et MONTANT_TOTAL est alors fourni a la main)
-- ----------------------------------------------------------------------
ALTER TRIGGER trg_reservation_regles DISABLE;

INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, STATUT, MONTANT_TOTAL, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 3, '102', 1, TRUNC(SYSDATE)-20, TRUNC(SYSDATE)-17, TRUNC(SYSDATE)-35, 'TERMINEE', 285, 50, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, STATUT, MONTANT_TOTAL, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 4, '201', 2, TRUNC(SYSDATE)-15, TRUNC(SYSDATE)-10, TRUNC(SYSDATE)-40, 'TERMINEE', 900, 200, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, STATUT, MONTANT_TOTAL, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 8, '304', 3, TRUNC(SYSDATE)-12, TRUNC(SYSDATE)-9, TRUNC(SYSDATE)-30, 'TERMINEE', 900, 300, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, STATUT, MONTANT_TOTAL, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 13, '205', 5, TRUNC(SYSDATE)-9, TRUNC(SYSDATE)-5, TRUNC(SYSDATE)-25, 'TERMINEE', 1120, 300, 'O');

ALTER TRIGGER trg_reservation_regles ENABLE;

--    7b. Reservations en cours et a venir : tous les controles s'appliquent (capacite, dispo, total calcule)
--        Sejours qui commencent aujourd'hui (chambres 201, 303, 301 -> OCCUPEE par trigger)
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 1, '201', 2, TRUNC(SYSDATE), TRUNC(SYSDATE)+3, TRUNC(SYSDATE)-12, 150, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 4, '303', 2, TRUNC(SYSDATE), TRUNC(SYSDATE)+2, TRUNC(SYSDATE)-8, 200, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 8, '301', 2, TRUNC(SYSDATE), TRUNC(SYSDATE)+5, TRUNC(SYSDATE)-20, 400, 'O');
--        Arrivees a venir
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 2, '101', 1, TRUNC(SYSDATE)+2, TRUNC(SYSDATE)+4, TRUNC(SYSDATE)-6, 50, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 3, '103', 2, TRUNC(SYSDATE)+3, TRUNC(SYSDATE)+7, TRUNC(SYSDATE)-2, 100, 'N');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 5, '204', 4, TRUNC(SYSDATE)+4, TRUNC(SYSDATE)+9, TRUNC(SYSDATE)-15, 300, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 6, '102', 1, TRUNC(SYSDATE)+5, TRUNC(SYSDATE)+7, TRUNC(SYSDATE)-1, 40, 'N');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 7, '104', 2, TRUNC(SYSDATE)+6, TRUNC(SYSDATE)+8, TRUNC(SYSDATE)-9, 80, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 9, '202', 2, TRUNC(SYSDATE)+7, TRUNC(SYSDATE)+10, TRUNC(SYSDATE)-3, 150, 'N');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 10, '203', 2, TRUNC(SYSDATE)+8, TRUNC(SYSDATE)+12, TRUNC(SYSDATE)-10, 200, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 11, '302', 4, TRUNC(SYSDATE)+10, TRUNC(SYSDATE)+14, TRUNC(SYSDATE)-18, 500, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 13, '205', 5, TRUNC(SYSDATE)+12, TRUNC(SYSDATE)+16, TRUNC(SYSDATE)-22, 400, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 14, '304', 4, TRUNC(SYSDATE)+15, TRUNC(SYSDATE)+20, TRUNC(SYSDATE)-4, 500, 'N');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 15, '305', 2, TRUNC(SYSDATE)+20, TRUNC(SYSDATE)+23, TRUNC(SYSDATE)-14, 600, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 12, '201', 2, TRUNC(SYSDATE)+3, TRUNC(SYSDATE)+6, TRUNC(SYSDATE)-5, 100, 'N');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 1, '103', 2, TRUNC(SYSDATE)+10, TRUNC(SYSDATE)+12, TRUNC(SYSDATE)-7, 100, 'O');
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART, DATE_RESERVATION, MONTANT_Reserv, PAYE)
VALUES (seq_reservation.NEXTVAL, 2, '101', 1, TRUNC(SYSDATE)+10, TRUNC(SYSDATE)+11, TRUNC(SYSDATE)-3, 50, 'N');

-- ----------------------------------------------------------------------
-- 8. MOUVEMENTS_RESERVATION : remplie automatiquement par trg_reservation_historique
--    (numeros de reservation : 5-7 = sejours du jour, 8-21 = a venir ; 1-4 = sejours passes)
--    8a. 6 annulations manuelles (reservations 10, 11, 13, 17, 20, 21)
-- ----------------------------------------------------------------------
-- numerotation : passes = 1-4 ; du jour = 5,6,7 ; a venir = 8 (101) 9 (103) 10 (204) 11 (102) 12 (104)
--                13 (202) 14 (203) 15 (302) 16 (205) 17 (304) 18 (305) 19 (201) 20 (103) 21 (101)
UPDATE RESERVATION SET STATUT = 'ANNULEE' WHERE NumReserv IN (10, 11, 13, 17, 20, 21);

--    8b. 9 modifications de dates (nouvelle verification de disponibilite par trg_reservation_dispo)
UPDATE RESERVATION SET DATE_ARRIVEE = TRUNC(SYSDATE)+3,  DATE_DEPART = TRUNC(SYSDATE)+5  WHERE NumReserv = 8;
UPDATE RESERVATION SET DATE_ARRIVEE = TRUNC(SYSDATE)+7,  DATE_DEPART = TRUNC(SYSDATE)+9  WHERE NumReserv = 12;
UPDATE RESERVATION SET DATE_ARRIVEE = TRUNC(SYSDATE)+8,  DATE_DEPART = TRUNC(SYSDATE)+11 WHERE NumReserv = 14;
UPDATE RESERVATION SET DATE_ARRIVEE = TRUNC(SYSDATE)+11, DATE_DEPART = TRUNC(SYSDATE)+15 WHERE NumReserv = 15;
UPDATE RESERVATION SET DATE_ARRIVEE = TRUNC(SYSDATE)+13, DATE_DEPART = TRUNC(SYSDATE)+16 WHERE NumReserv = 16;
UPDATE RESERVATION SET DATE_ARRIVEE = TRUNC(SYSDATE)+21, DATE_DEPART = TRUNC(SYSDATE)+24 WHERE NumReserv = 18;
UPDATE RESERVATION SET DATE_ARRIVEE = TRUNC(SYSDATE)+4,  DATE_DEPART = TRUNC(SYSDATE)+6  WHERE NumReserv = 19;
UPDATE RESERVATION SET DATE_DEPART  = TRUNC(SYSDATE)+6                                    WHERE NumReserv = 7;
UPDATE RESERVATION SET DATE_DEPART  = TRUNC(SYSDATE)+3                                    WHERE NumReserv = 6;

--    8c. dates de mouvement variees (la table n'a pas de trigger)
UPDATE MOUVEMENTS_RESERVATION SET DATE_MOUV = SYSDATE - MOD(IdMouv * 3, 11);

-- ----------------------------------------------------------------------
-- 9. CHAMBRE : une chambre en maintenance (aucune reservation sur la 105)
-- ----------------------------------------------------------------------
UPDATE CHAMBRE SET STATUT = 'MAINTENANCE' WHERE NumChambre = '105';

-- ----------------------------------------------------------------------
-- 10. NETTOYAGE : les 15 chambres sont nettoyees aujourd'hui (condition de la table CHAMBRE),
--     avec au plus 5 chambres par employe et par demi-journee
-- ----------------------------------------------------------------------
INSERT INTO NETTOYAGE (IdNet, NumChambre, DATE_NETTOYAGE, IdEMPLOYE, PERIODE)
SELECT seq_nettoyage.NEXTVAL, NumChambre, TRUNC(SYSDATE), 6,  'MATIN'      FROM CHAMBRE WHERE NumChambre IN ('101','102','103');
INSERT INTO NETTOYAGE (IdNet, NumChambre, DATE_NETTOYAGE, IdEMPLOYE, PERIODE)
SELECT seq_nettoyage.NEXTVAL, NumChambre, TRUNC(SYSDATE), 7,  'MATIN'      FROM CHAMBRE WHERE NumChambre IN ('104','105','201');
INSERT INTO NETTOYAGE (IdNet, NumChambre, DATE_NETTOYAGE, IdEMPLOYE, PERIODE)
SELECT seq_nettoyage.NEXTVAL, NumChambre, TRUNC(SYSDATE), 8,  'MATIN'      FROM CHAMBRE WHERE NumChambre IN ('202','203');
INSERT INTO NETTOYAGE (IdNet, NumChambre, DATE_NETTOYAGE, IdEMPLOYE, PERIODE)
SELECT seq_nettoyage.NEXTVAL, NumChambre, TRUNC(SYSDATE), 9,  'APRES-MIDI' FROM CHAMBRE WHERE NumChambre IN ('204','205','301');
INSERT INTO NETTOYAGE (IdNet, NumChambre, DATE_NETTOYAGE, IdEMPLOYE, PERIODE)
SELECT seq_nettoyage.NEXTVAL, NumChambre, TRUNC(SYSDATE), 10, 'APRES-MIDI' FROM CHAMBRE WHERE NumChambre IN ('302','303','304');
INSERT INTO NETTOYAGE (IdNet, NumChambre, DATE_NETTOYAGE, IdEMPLOYE, PERIODE)
SELECT seq_nettoyage.NEXTVAL, NumChambre, TRUNC(SYSDATE), 11, 'APRES-MIDI' FROM CHAMBRE WHERE NumChambre IN ('305');

-- annulation logique du nettoyage de la 305 (encore PROGRAMMER), puis reprogrammation par une autre employee
UPDATE NETTOYAGE SET ANNULE = 'O' WHERE NumChambre = '305' AND DATE_NETTOYAGE = TRUNC(SYSDATE) AND ANNULE = 'N';
INSERT INTO NETTOYAGE (IdNet, NumChambre, DATE_NETTOYAGE, IdEMPLOYE, PERIODE, OBSERVATION)
VALUES (seq_nettoyage.NEXTVAL, '305', TRUNC(SYSDATE), 14, 'APRES-MIDI', 'Reprogramme : employee precedente absente');

-- nettoyages de demain (tous a l'etat PROGRAMMER)
INSERT INTO NETTOYAGE (IdNet, NumChambre, DATE_NETTOYAGE, IdEMPLOYE, PERIODE)
SELECT seq_nettoyage.NEXTVAL, NumChambre, TRUNC(SYSDATE)+1, 12, 'MATIN'      FROM CHAMBRE WHERE NumChambre IN ('101','102','103','104','105');
INSERT INTO NETTOYAGE (IdNet, NumChambre, DATE_NETTOYAGE, IdEMPLOYE, PERIODE)
SELECT seq_nettoyage.NEXTVAL, NumChambre, TRUNC(SYSDATE)+1, 13, 'MATIN'      FROM CHAMBRE WHERE NumChambre IN ('201','202');
INSERT INTO NETTOYAGE (IdNet, NumChambre, DATE_NETTOYAGE, IdEMPLOYE, PERIODE)
SELECT seq_nettoyage.NEXTVAL, NumChambre, TRUNC(SYSDATE)+1, 14, 'APRES-MIDI' FROM CHAMBRE WHERE NumChambre IN ('203','204');

-- avancement des nettoyages du jour : PROGRAMMER -> ENCOURS -> TERMINER (le jour meme)
UPDATE NETTOYAGE SET EtatNet = 'ENCOURS'
WHERE DATE_NETTOYAGE = TRUNC(SYSDATE) AND ANNULE = 'N' AND NumChambre IN ('101','102','103','104','105','202','203');
UPDATE NETTOYAGE SET EtatNet = 'TERMINER'
WHERE DATE_NETTOYAGE = TRUNC(SYSDATE) AND ANNULE = 'N' AND NumChambre IN ('101','102','104');
-- 2e nettoyage de la 101 le meme jour, avec la raison en observation
UPDATE NETTOYAGE SET NOMBRE_NETTOYAGES = 2, OBSERVATION = 'Deuxieme nettoyage : client a renverse du cafe'
WHERE NumChambre = '101' AND DATE_NETTOYAGE = TRUNC(SYSDATE) AND ANNULE = 'N';
UPDATE NETTOYAGE SET OBSERVATION = 'Chambre tres sale, nettoyage long'
WHERE NumChambre = '103' AND DATE_NETTOYAGE = TRUNC(SYSDATE) AND ANNULE = 'N';

COMMIT;

-- ----------------------------------------------------------------------
-- 11. VERIFICATION : nombre de lignes par table
-- ----------------------------------------------------------------------
SELECT 'EMPLOYE' tbl, COUNT(*) nb FROM EMPLOYE UNION ALL
SELECT 'UTILISATEUR', COUNT(*) FROM UTILISATEUR UNION ALL
SELECT 'CLIENT', COUNT(*) FROM CLIENT UNION ALL
SELECT 'EQUIPEMENT', COUNT(*) FROM EQUIPEMENT UNION ALL
SELECT 'CHAMBRE', COUNT(*) FROM CHAMBRE UNION ALL
SELECT 'CHAMBRE_EQUIPEMENT', COUNT(*) FROM CHAMBRE_EQUIPEMENT UNION ALL
SELECT 'RESERVATION', COUNT(*) FROM RESERVATION UNION ALL
SELECT 'MOUVEMENTS_RESERVATION', COUNT(*) FROM MOUVEMENTS_RESERVATION UNION ALL
SELECT 'NETTOYAGE', COUNT(*) FROM NETTOYAGE;
-- attendu : 15, 15, 15, 15, 15, plus de 15, 21, 15, 25 (25 = 24 nettoyages + 1 annule puis reprogramme)

SELECT NumChambre, STATUT FROM CHAMBRE ORDER BY NumChambre;   -- 201, 301, 303 OCCUPEE ; 105 MAINTENANCE ; autres DISPONIBLE
SELECT * FROM VW_CHAMBRES_NON_NETTOYEES;                        -- attendu : aucune ligne
