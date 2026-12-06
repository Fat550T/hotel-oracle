-- ======================================================================
-- GESTION DES PRIVILEGES  (a executer en HOTEL, avec F5)
-- Prerequis : PKG_GEST_UTILISATEURS et PKG_GEST_NETTOYAGE deja compiles, roles ROLE_xxx crees.
--
-- Principe : les roles n'ont AUCUN droit direct d'ecriture sur les tables.
--   - consultation  -> uniquement a travers des VUES (schemas externes), en lecture seule
--   - modification  -> uniquement a travers les PACKAGES (EXECUTE), qui appliquent les regles
-- ======================================================================

-- ----------------------------------------------------------------------
-- 1. Schemas externes (vues en lecture seule)
-- ----------------------------------------------------------------------

-- Employes sans le salaire (consultation par le chef du personnel)
CREATE OR REPLACE VIEW V_EMPLOYE_PERSONNEL AS
SELECT IdEMPLOYE, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, STATUT, HEURE_DEBUT, HEURE_FIN
FROM EMPLOYE
WITH READ ONLY;

-- Utilisateurs SANS le mot de passe (administrateur)
CREATE OR REPLACE VIEW V_UTILISATEUR AS
SELECT u.IdUTILISATEUR, u.Login, u.ROLE, e.IdEMPLOYE, e.NomEmp, e.PrenomEmp, e.STATUT AS STATUT_EMPLOYE
FROM UTILISATEUR u JOIN EMPLOYE e ON e.IdEMPLOYE = u.IdEMPLOYE
WITH READ ONLY;

-- Chambres avec position par rapport a la mer et liste des equipements
CREATE OR REPLACE VIEW V_CHAMBRE_CONSULTATION AS
SELECT c.NumChambre, c.TypeChambre, c.CAPACITE, c.PRIX_NUIT, c.POSITION_MER, c.STATUT,
       (SELECT LISTAGG(q.LibelleEquip, ', ') WITHIN GROUP (ORDER BY q.LibelleEquip)
        FROM CHAMBRE_EQUIPEMENT ce JOIN EQUIPEMENT q ON q.IdEquip = ce.IdEquip
        WHERE ce.NumChambre = c.NumChambre) AS EQUIPEMENTS
FROM CHAMBRE c
WITH READ ONLY;

-- Clients (receptionniste)
CREATE OR REPLACE VIEW V_CLIENT_CONSULTATION AS
SELECT IdClt, TypeClt, Nomclt, PremonClt, TelClt, EmailClt
FROM CLIENT
WITH READ ONLY;

-- Reservations avec le nom du client (receptionniste et chef du personnel)
CREATE OR REPLACE VIEW V_RESERVATION_CONSULTATION AS
SELECT r.NumReserv, r.IdClt, c.Nomclt, c.PremonClt, r.NumChambre, r.NbrPersonne,
       r.DATE_ARRIVEE, r.DATE_DEPART, r.DATE_RESERVATION, r.STATUT,
       r.MONTANT_TOTAL, r.MONTANT_Reserv, r.PAYE
FROM RESERVATION r JOIN CLIENT c ON c.IdClt = r.IdClt
WITH READ ONLY;

-- Historique des reservations (chef du personnel)
CREATE OR REPLACE VIEW V_HISTORIQUE_RESERVATION AS
SELECT IdMouv, DATE_MOUV, TYPE_MOUV, NumReserv, IdClt, MONTANT_Reserv,
       DATE_DEB, DATE_FIN, NOUV_DATE_DEB, NOUV_DATE_FIN
FROM MOUVEMENTS_RESERVATION
WITH READ ONLY;

-- Une femme de chambre ne voit QUE ses propres nettoyages (non annules)
CREATE OR REPLACE VIEW V_MES_NETTOYAGES AS
SELECT n.IdNet, n.NumChambre, n.DATE_NETTOYAGE, n.PERIODE, n.NOMBRE_NETTOYAGES, n.EtatNet, n.OBSERVATION
FROM NETTOYAGE n
WHERE n.ANNULE = 'N'
  AND n.IdEMPLOYE = (SELECT u.IdEMPLOYE FROM UTILISATEUR u
                     WHERE u.Login = LOWER(SYS_CONTEXT('USERENV', 'SESSION_USER')))
WITH READ ONLY;

-- ----------------------------------------------------------------------
-- 2. Attribution des droits
-- ----------------------------------------------------------------------

-- ADMINISTRATEUR : utilisateurs et privileges, employes, consultation des chambres, nettoyages
GRANT EXECUTE ON PKG_GEST_UTILISATEURS TO ROLE_ADMINISTRATEUR;
GRANT EXECUTE ON PKG_GEST_NETTOYAGE    TO ROLE_ADMINISTRATEUR;
GRANT SELECT  ON V_UTILISATEUR         TO ROLE_ADMINISTRATEUR;
GRANT SELECT, INSERT, UPDATE ON EMPLOYE TO ROLE_ADMINISTRATEUR;   -- pas de DELETE : desactivation via STATUT
GRANT SELECT  ON V_CHAMBRE_CONSULTATION TO ROLE_ADMINISTRATEUR;

-- CHEF DU PERSONNEL : affecte et annule les nettoyages, consulte employes, chambres, reservations
GRANT EXECUTE ON PKG_GEST_NETTOYAGE        TO ROLE_CHEF_PERSONNEL;
GRANT SELECT  ON V_EMPLOYE_PERSONNEL       TO ROLE_CHEF_PERSONNEL;
GRANT SELECT  ON V_CHAMBRE_CONSULTATION    TO ROLE_CHEF_PERSONNEL;
GRANT SELECT  ON V_RESERVATION_CONSULTATION TO ROLE_CHEF_PERSONNEL;
GRANT SELECT  ON V_HISTORIQUE_RESERVATION  TO ROLE_CHEF_PERSONNEL;

-- RECEPTIONNISTE : consulte chambres, clients et reservations (les ecritures : package Reservations)
GRANT SELECT  ON V_CHAMBRE_CONSULTATION     TO ROLE_RECEPTIONNISTE;
GRANT SELECT  ON V_CLIENT_CONSULTATION      TO ROLE_RECEPTIONNISTE;
GRANT SELECT  ON V_RESERVATION_CONSULTATION TO ROLE_RECEPTIONNISTE;

-- FEMME DE CHAMBRE : voit ses nettoyages et en modifie l'etat (le package refuse affecter/annuler et
--                    limite modifier a l'etat de SES nettoyages)
GRANT EXECUTE ON PKG_GEST_NETTOYAGE TO ROLE_FEMME_DE_CHAMBRE;
GRANT SELECT  ON V_MES_NETTOYAGES   TO ROLE_FEMME_DE_CHAMBRE;

-- ----------------------------------------------------------------------
-- 3. Verification : liste des droits donnes aux roles (utile pour le rapport)
-- ----------------------------------------------------------------------
SELECT grantee, table_name, privilege
FROM USER_TAB_PRIVS_MADE
WHERE grantee LIKE 'ROLE_%'
ORDER BY grantee, table_name, privilege;
