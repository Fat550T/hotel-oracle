-- ======================================================================
-- Table NOTIFICATION : journal des notifications envoyees aux clients
-- (confirmation, rappel, annulation). L'envoi reel (mail/SMS) est simule par cette table.
-- A executer en HOTEL, une seule fois.
-- ======================================================================
CREATE SEQUENCE seq_notification START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE NOTIFICATION (
    IdNotif      NUMBER,
    NumReserv    NUMBER         NOT NULL,
    IdClt        NUMBER         NOT NULL,
    TypeNotif    VARCHAR2(15)   NOT NULL,
    Canal        VARCHAR2(10)   DEFAULT 'EMAIL' NOT NULL,
    Destinataire VARCHAR2(100),
    Message      VARCHAR2(1000) NOT NULL,
    DateEnvoi    DATE           DEFAULT SYSDATE NOT NULL,

    CONSTRAINT PK_NOTIFICATION PRIMARY KEY (IdNotif),
    CONSTRAINT FK_NOTIF_RES    FOREIGN KEY (NumReserv) REFERENCES RESERVATION (NumReserv),
    CONSTRAINT FK_NOTIF_CLIENT FOREIGN KEY (IdClt)     REFERENCES CLIENT (IdClt),
    CONSTRAINT CK_NOTIF_TYPE   CHECK (TypeNotif IN ('CONFIRMATION','RAPPEL','ANNULATION')),
    CONSTRAINT CK_NOTIF_CANAL  CHECK (Canal IN ('EMAIL','SMS'))
);

CREATE INDEX idx_notif_res    ON NOTIFICATION (NumReserv, TypeNotif);
CREATE INDEX idx_notif_client ON NOTIFICATION (IdClt);
