-- ======================================================================
-- PKG_MESSAGES : package de tous les messages + triggers qui l'utilisent
-- Version 2 (comptes Oracle reels). Executer avec F5 (Run Script), APRES le script de creation de la base.
-- Ce fichier ne contient QUE le package (specification + corps). Les 9 triggers deja crees
-- avec la premiere version restent valides : ils se recompilent seuls.
-- ======================================================================

-- ----- Specification -----
CREATE OR REPLACE PACKAGE PKG_MESSAGES AS
    -- Package unique de tous les messages de l'application (erreurs et notifications).
    -- Les gabarits utilisent %1 a %6 pour les valeurs a inserer.

    -- ===== Codes d'erreur (utilises par les triggers et les packages) =====
    c_client_doublon           CONSTANT NUMBER := -20001;
    c_tel_client_invalide      CONSTANT NUMBER := -20002;
    c_email_client_invalide    CONSTANT NUMBER := -20003;
    c_tel_employe_invalide     CONSTANT NUMBER := -20011;
    c_email_employe_invalide   CONSTANT NUMBER := -20012;
    c_chambre_inexistante      CONSTANT NUMBER := -20030;
    c_capacite_depassee        CONSTANT NUMBER := -20031;
    c_arrivee_passee           CONSTANT NUMBER := -20032;
    c_resa_non_modifiable      CONSTANT NUMBER := -20033;
    c_chambre_reservee         CONSTANT NUMBER := -20034;
    c_creation_confirmee       CONSTANT NUMBER := -20035;
    c_une_nuitee               CONSTANT NUMBER := -20036;
    c_chambre_maintenance      CONSTANT NUMBER := -20037;
    c_acompte_superieur        CONSTANT NUMBER := -20038;
    c_employe_inexistant       CONSTANT NUMBER := -20040;
    c_affectation_invalide     CONSTANT NUMBER := -20041;
    c_etat_initial             CONSTANT NUMBER := -20042;
    c_max_5_chambres           CONSTANT NUMBER := -20043;
    c_champs_modifiables       CONSTANT NUMBER := -20044;
    c_nettoyage_annule         CONSTANT NUMBER := -20045;
    c_annulation_impossible    CONSTANT NUMBER := -20046;
    c_jour_meme                CONSTANT NUMBER := -20047;
    c_transition_interdite     CONSTANT NUMBER := -20048;
    c_date_passee              CONSTANT NUMBER := -20049;
    c_cree_annule              CONSTANT NUMBER := -20050;
    c_nombre_diminue           CONSTANT NUMBER := -20051;
    c_login_utilise            CONSTANT NUMBER := -20060;
    c_utilisateur_introuvable  CONSTANT NUMBER := -20061;
    c_mdp_trop_court           CONSTANT NUMBER := -20062;
    c_identifiants_incorrects  CONSTANT NUMBER := -20063;
    c_employe_a_compte         CONSTANT NUMBER := -20064;
    c_employe_inactif          CONSTANT NUMBER := -20065;
    c_dernier_admin            CONSTANT NUMBER := -20066;
    c_ancien_mdp_incorrect     CONSTANT NUMBER := -20067;
    c_login_invalide           CONSTANT NUMBER := -20068;
    -- ===== Ajouts : comptes Oracle reels =====
    c_role_invalide            CONSTANT NUMBER := -20069;
    c_mdp_invalide             CONSTANT NUMBER := -20070;
    c_compte_oracle_erreur     CONSTANT NUMBER := -20071;
    c_login_non_modifiable     CONSTANT NUMBER := -20072;
    c_compte_connecte          CONSTANT NUMBER := -20073;
    c_compte_oracle_existe     CONSTANT NUMBER := -20074;
    c_role_incoherent          CONSTANT NUMBER := -20075;
    c_droits_insuffisants      CONSTANT NUMBER := -20076;
    -- ===== Ajouts : gestion du nettoyage =====
    c_nettoyage_introuvable    CONSTANT NUMBER := -20080;
    c_chambre_deja_programmee  CONSTANT NUMBER := -20081;
    c_periode_invalide         CONSTANT NUMBER := -20082;
    c_etat_invalide            CONSTANT NUMBER := -20083;
    c_observation_obligatoire  CONSTANT NUMBER := -20084;
    c_non_autorise             CONSTANT NUMBER := -20085;
    c_nettoyage_autrui         CONSTANT NUMBER := -20086;
    c_parametre_obligatoire    CONSTANT NUMBER := -20087;
    -- ===== Ajouts : gestion des reservations =====
    c_reservation_introuvable  CONSTANT NUMBER := -20090;
    c_client_inexistant        CONSTANT NUMBER := -20091;
    c_hors_heures_travail      CONSTANT NUMBER := -20092;
    c_annulation_tardive       CONSTANT NUMBER := -20093;
    c_deja_paye                CONSTANT NUMBER := -20094;
    c_acompte_invalide         CONSTANT NUMBER := -20095;
    -- ===== Ajouts : triggers LDD et connexions =====
    c_suppression_table_interdite CONSTANT NUMBER := -20100;
    c_connexion_refusee           CONSTANT NUMBER := -20101;

    -- Texte d'un message a partir de son code (gabarit + valeurs)
    FUNCTION get_message (p_code IN NUMBER,
                          p1 IN VARCHAR2 DEFAULT NULL, p2 IN VARCHAR2 DEFAULT NULL,
                          p3 IN VARCHAR2 DEFAULT NULL, p4 IN VARCHAR2 DEFAULT NULL) RETURN VARCHAR2;

    -- Leve l'erreur Oracle correspondant au code, avec le message formate
    PROCEDURE raise_error (p_code IN NUMBER,
                           p1 IN VARCHAR2 DEFAULT NULL, p2 IN VARCHAR2 DEFAULT NULL,
                           p3 IN VARCHAR2 DEFAULT NULL, p4 IN VARCHAR2 DEFAULT NULL);

    -- ===== Notifications envoyees au client (cas Reservation) =====
    FUNCTION notif_confirmation (p_nom IN VARCHAR2, p_numreserv IN NUMBER, p_chambre IN VARCHAR2,
                                 p_arrivee IN DATE, p_depart IN DATE, p_acompte IN NUMBER) RETURN VARCHAR2;
    FUNCTION notif_rappel (p_nom IN VARCHAR2, p_numreserv IN NUMBER, p_chambre IN VARCHAR2,
                           p_arrivee IN DATE) RETURN VARCHAR2;
    FUNCTION notif_annulation (p_nom IN VARCHAR2, p_numreserv IN NUMBER, p_chambre IN VARCHAR2,
                               p_arrivee IN DATE, p_depart IN DATE) RETURN VARCHAR2;
END PKG_MESSAGES;
/

-- ----- Corps -----
CREATE OR REPLACE PACKAGE BODY PKG_MESSAGES AS

    -- Remplace %1 ... %6 par les valeurs fournies
    FUNCTION fmt (p_tpl IN VARCHAR2,
                  p1 IN VARCHAR2 DEFAULT NULL, p2 IN VARCHAR2 DEFAULT NULL, p3 IN VARCHAR2 DEFAULT NULL,
                  p4 IN VARCHAR2 DEFAULT NULL, p5 IN VARCHAR2 DEFAULT NULL, p6 IN VARCHAR2 DEFAULT NULL)
    RETURN VARCHAR2 IS
        v VARCHAR2(4000) := p_tpl;
    BEGIN
        v := REPLACE(v, '%1', p1);
        v := REPLACE(v, '%2', p2);
        v := REPLACE(v, '%3', p3);
        v := REPLACE(v, '%4', p4);
        v := REPLACE(v, '%5', p5);
        v := REPLACE(v, '%6', p6);
        RETURN v;
    END fmt;

    -- Gabarit associe a un code d'erreur
    FUNCTION get_template (p_code IN NUMBER) RETURN VARCHAR2 IS
    BEGIN
        RETURN CASE p_code
            WHEN c_client_doublon THEN 'Client deja existant : %1 (meme identite, sans email ni telephone different)'
            WHEN c_tel_client_invalide THEN 'Numero de telephone invalide : %1 (attendu : 8 a 15 chiffres, + optionnel)'
            WHEN c_email_client_invalide THEN 'Adresse email invalide : %1'
            WHEN c_tel_employe_invalide THEN 'Numero de telephone invalide : %1 (attendu : 8 chiffres, +216 optionnel)'
            WHEN c_email_employe_invalide THEN 'Adresse email invalide : %1'
            WHEN c_chambre_inexistante THEN 'Chambre inexistante : %1'
            WHEN c_capacite_depassee THEN 'Capacite depassee : la chambre %1 accepte %2 personne(s) maximum'
            WHEN c_arrivee_passee THEN 'La date d''arrivee doit etre superieure ou egale a la date du jour'
            WHEN c_resa_non_modifiable THEN 'Reservation %1 : modification impossible'
            WHEN c_chambre_reservee THEN 'Chambre deja reservee sur tout ou partie de cette periode'
            WHEN c_creation_confirmee THEN 'Une reservation doit etre creee a l''etat CONFIRMEE'
            WHEN c_une_nuitee THEN 'La reservation doit comporter au moins une nuitee'
            WHEN c_chambre_maintenance THEN 'Chambre %1 en maintenance : non reservable'
            WHEN c_acompte_superieur THEN 'Acompte (%1) superieur au montant total (%2)'
            WHEN c_employe_inexistant THEN 'Employe inexistant : %1'
            WHEN c_affectation_invalide THEN 'Le nettoyage doit etre affecte a une femme de chambre active'
            WHEN c_etat_initial THEN 'Un nettoyage doit etre cree a l''etat PROGRAMMER'
            WHEN c_max_5_chambres THEN 'Maximum 5 chambres par demi-journee pour l''employe %1'
            WHEN c_champs_modifiables THEN 'Seuls le nombre, l''etat et l''observation sont modifiables'
            WHEN c_nettoyage_annule THEN 'Nettoyage annule : modification impossible'
            WHEN c_annulation_impossible THEN 'Annulation impossible : le nettoyage est deja commence'
            WHEN c_jour_meme THEN 'Modification possible uniquement le jour du nettoyage'
            WHEN c_transition_interdite THEN 'Transition interdite : %1 -> %2'
            WHEN c_date_passee THEN 'La date de nettoyage ne peut pas etre dans le passe'
            WHEN c_cree_annule THEN 'Un nettoyage ne peut pas etre cree deja annule'
            WHEN c_nombre_diminue THEN 'Le nombre de nettoyages ne peut pas diminuer'
            WHEN c_login_utilise THEN 'Login deja utilise : %1'
            WHEN c_utilisateur_introuvable THEN 'Utilisateur introuvable : %1'
            WHEN c_mdp_trop_court THEN 'Mot de passe trop court (minimum %1 caracteres)'
            WHEN c_identifiants_incorrects THEN 'Login ou mot de passe incorrect'
            WHEN c_employe_a_compte THEN 'L''employe %1 possede deja un compte'
            WHEN c_employe_inactif THEN 'Employe inactif : %1'
            WHEN c_dernier_admin THEN 'Operation impossible : il doit rester au moins un administrateur'
            WHEN c_ancien_mdp_incorrect THEN 'Ancien mot de passe incorrect'
            WHEN c_login_invalide THEN 'Login invalide : 4 a 20 caracteres (lettres minuscules, chiffres, point, tiret, souligne)'
            WHEN c_role_invalide THEN 'Role invalide : %1 (ADMINISTRATEUR, RECEPTIONNISTE, CHEF PERSONNEL ou FEMME DE CHAMBRE)'
            WHEN c_mdp_invalide THEN 'Mot de passe invalide : le caractere guillemet (") est interdit'
            WHEN c_compte_oracle_erreur THEN 'Erreur sur le compte Oracle %1 : %2'
            WHEN c_login_non_modifiable THEN 'Le login %1 est lie a un compte Oracle : il ne peut pas etre renomme (supprimer puis recreer le compte)'
            WHEN c_compte_connecte THEN 'Le compte Oracle %1 est actuellement connecte : operation impossible'
            WHEN c_compte_oracle_existe THEN 'Un utilisateur Oracle nomme %1 existe deja : choisir un autre login'
            WHEN c_role_incoherent THEN 'Le role %1 ne correspond pas au poste de l''employe (%2)'
            WHEN c_droits_insuffisants THEN 'Droits insuffisants pour gerer les comptes Oracle (executer le script 01_system_droits.sql)'
            WHEN c_nettoyage_introuvable THEN 'Nettoyage introuvable : %1'
            WHEN c_chambre_deja_programmee THEN 'La chambre %1 a deja un nettoyage programme le %2'
            WHEN c_periode_invalide THEN 'Periode invalide : %1 (MATIN ou APRES-MIDI)'
            WHEN c_etat_invalide THEN 'Etat invalide : %1 (PROGRAMMER, ENCOURS ou TERMINER)'
            WHEN c_observation_obligatoire THEN 'Observation obligatoire : indiquer la raison du nettoyage supplementaire'
            WHEN c_non_autorise THEN 'Operation non autorisee pour votre profil'
            WHEN c_nettoyage_autrui THEN 'Ce nettoyage est affecte a un autre employe'
            WHEN c_parametre_obligatoire THEN 'Parametre obligatoire manquant : %1'
            WHEN c_reservation_introuvable THEN 'Reservation introuvable : %1'
            WHEN c_client_inexistant THEN 'Client inexistant : %1'
            WHEN c_hors_heures_travail THEN 'Action possible uniquement pendant vos heures de travail (%1h - %2h)'
            WHEN c_annulation_tardive THEN 'Annulation manuelle impossible : le client doit prevenir avant le jour d''arrivee'
            WHEN c_deja_paye THEN 'Reservation %1 : montant total deja paye'
            WHEN c_acompte_invalide THEN 'Le montant des frais de reservation doit etre strictement positif'
            WHEN c_suppression_table_interdite THEN 'Suppression de la table %1 interdite : table protegee'
            WHEN c_connexion_refusee THEN 'Connexion refusee : le compte %1 est desactive (employe inactif)'
            ELSE NULL
        END;
    END get_template;

    FUNCTION get_message (p_code IN NUMBER,
                          p1 IN VARCHAR2 DEFAULT NULL, p2 IN VARCHAR2 DEFAULT NULL,
                          p3 IN VARCHAR2 DEFAULT NULL, p4 IN VARCHAR2 DEFAULT NULL) RETURN VARCHAR2 IS
        v_tpl VARCHAR2(4000) := get_template(p_code);
    BEGIN
        IF v_tpl IS NULL THEN
            RETURN 'Erreur inconnue (code ' || p_code || ')';
        END IF;
        RETURN fmt(v_tpl, p1, p2, p3, p4);
    END get_message;

    PROCEDURE raise_error (p_code IN NUMBER,
                           p1 IN VARCHAR2 DEFAULT NULL, p2 IN VARCHAR2 DEFAULT NULL,
                           p3 IN VARCHAR2 DEFAULT NULL, p4 IN VARCHAR2 DEFAULT NULL) IS
    BEGIN
        IF p_code BETWEEN -20999 AND -20000 THEN
            RAISE_APPLICATION_ERROR(p_code, get_message(p_code, p1, p2, p3, p4));
        ELSE
            RAISE_APPLICATION_ERROR(-20999, get_message(p_code, p1, p2, p3, p4));
        END IF;
    END raise_error;

    -- ===== Notifications =====
    FUNCTION notif_confirmation (p_nom IN VARCHAR2, p_numreserv IN NUMBER, p_chambre IN VARCHAR2,
                                 p_arrivee IN DATE, p_depart IN DATE, p_acompte IN NUMBER) RETURN VARCHAR2 IS
    BEGIN
        RETURN fmt('Bonjour %1, votre reservation numero %2 est confirmee : chambre %3, du %4 au %5. '
                   || 'Frais de reservation de %6 DT recus. Le montant total du sejour est a regler au plus tard le jour d''arrivee.',
                   p_nom, p_numreserv, p_chambre,
                   TO_CHAR(p_arrivee, 'DD/MM/YYYY'), TO_CHAR(p_depart, 'DD/MM/YYYY'), p_acompte);
    END notif_confirmation;

    FUNCTION notif_rappel (p_nom IN VARCHAR2, p_numreserv IN NUMBER, p_chambre IN VARCHAR2,
                           p_arrivee IN DATE) RETURN VARCHAR2 IS
    BEGIN
        RETURN fmt('Bonjour %1, rappel : votre arrivee est prevue le %2 (reservation numero %3, chambre %4). '
                   || 'Sans paiement du montant total ce jour-la, la reservation sera annulee.',
                   p_nom, TO_CHAR(p_arrivee, 'DD/MM/YYYY'), p_numreserv, p_chambre);
    END notif_rappel;

    FUNCTION notif_annulation (p_nom IN VARCHAR2, p_numreserv IN NUMBER, p_chambre IN VARCHAR2,
                               p_arrivee IN DATE, p_depart IN DATE) RETURN VARCHAR2 IS
    BEGIN
        RETURN fmt('Bonjour %1, votre reservation numero %2 (chambre %3, du %4 au %5) a ete annulee.',
                   p_nom, p_numreserv, p_chambre,
                   TO_CHAR(p_arrivee, 'DD/MM/YYYY'), TO_CHAR(p_depart, 'DD/MM/YYYY'));
    END notif_annulation;

END PKG_MESSAGES;
/
