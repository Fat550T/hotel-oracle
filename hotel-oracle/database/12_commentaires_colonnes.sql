-- ======================================================================
-- Precision de la signification des colonnes (aucune modification de structure ni de donnees)
--   MONTANT_Reserv : frais de reservation, payes a l'enregistrement
--   PAYE           : paiement du PRIX TOTAL du sejour
-- ======================================================================
COMMENT ON COLUMN RESERVATION.MONTANT_Reserv IS 'Frais de reservation (acompte), payes a l''enregistrement : condition pour que la reservation soit CONFIRMEE';
COMMENT ON COLUMN RESERVATION.PAYE IS 'O = prix total du sejour paye ; N = prix total non encore paye (annulation automatique le jour d''arrivee)';
