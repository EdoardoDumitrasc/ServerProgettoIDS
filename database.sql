PRAGMA foreign_keys=ON;
BEGIN;

-- uid -> username, nome, cognome, ruolo
-- username -> uid, nome, cognome, ruolo
CREATE TABLE utente (
    uid TEXT NOT NULL PRIMARY KEY,
    username TEXT NOT NULL UNIQUE,
    nome TEXT NOT NULL,
    cognome TEXT NOT NULL,
    ruolo TEXT NOT NULL CHECK(ruolo IN ('studente','docente'))
);

-- email -> uid, telefono
-- uid -> email, telefono
CREATE TABLE contatto (
    uid TEXT NOT NULL PRIMARY KEY REFERENCES utente,
    email TEXT NOT NULL UNIQUE,
    telefono TEXT
);

-- id -> docente, titolo, anno, inizio, fine, stato
CREATE TABLE attivita (
    id TEXT NOT NULL PRIMARY KEY,
    docente TEXT NOT NULL REFERENCES utente,
    titolo TEXT NOT NULL,
    anno INTEGER NOT NULL,
    inizio INTEGER NOT NULL,
    fine INTEGER NOT NULL CHECK(fine>=inizio),
    stato TEXT NOT NULL
);

-- id -> nome, attivita
CREATE TABLE gruppo (
    id TEXT NOT NULL PRIMARY KEY,
    nome TEXT NOT NULL,
    attivita TEXT REFERENCES attivita
);

CREATE TABLE appartenenza (
    gruppo TEXT NOT NULL REFERENCES gruppo,
    utente TEXT NOT NULL REFERENCES utente,
    PRIMARY KEY(gruppo,utente)
);

-- id -> nome, disciplina
CREATE TABLE scheda (
    id TEXT NOT NULL PRIMARY KEY,
    nome TEXT NOT NULL,
    disciplina TEXT NOT NULL CHECK(disciplina IN ('geo','chim','bot'))
);

-- id -> scheda, numero, pubblicata
-- scheda, numero -> id, pubblicata
CREATE TABLE versione (
    id TEXT NOT NULL PRIMARY KEY,
    scheda TEXT NOT NULL REFERENCES scheda,
    numero INTEGER NOT NULL CHECK(numero>0),
    pubblicata INTEGER,
    UNIQUE(scheda,numero)
);

CREATE TABLE abilitazione_scheda (
    attivita TEXT NOT NULL REFERENCES attivita,
    versione TEXT NOT NULL REFERENCES versione,
    PRIMARY KEY(attivita,versione)
);

-- id -> versione, codice, etichetta, tipo, unita, obbligatorio, minimo, massimo
-- versione, codice -> id, etichetta, tipo, unita, obbligatorio, minimo, massimo
CREATE TABLE parametro (
    id TEXT NOT NULL PRIMARY KEY,
    versione TEXT NOT NULL REFERENCES versione,
    codice TEXT NOT NULL,
    etichetta TEXT NOT NULL,
    tipo TEXT NOT NULL CHECK(tipo IN ('numero','testo','scelta')),
    unita TEXT,
    obbligatorio INTEGER NOT NULL CHECK(obbligatorio IN (0,1)),
    minimo REAL,
    massimo REAL,
    CHECK(minimo<=massimo),
    UNIQUE(versione,codice)
);

-- parametro, codice -> etichetta
CREATE TABLE opzione_parametro (
    parametro TEXT NOT NULL REFERENCES parametro,
    codice TEXT NOT NULL,
    etichetta TEXT NOT NULL,
    PRIMARY KEY(parametro,codice)
);

-- id -> attivita, autore, nome, lat, lon, quota, note, blocco_studenti, revisione_visibilita, modifica_limite
CREATE TABLE punto (
    id TEXT NOT NULL PRIMARY KEY,
    attivita TEXT NOT NULL REFERENCES attivita,
    autore TEXT NOT NULL REFERENCES utente,
    nome TEXT NOT NULL,
    lat REAL NOT NULL CHECK(lat BETWEEN -90 AND 90),
    lon REAL NOT NULL CHECK(lon BETWEEN -180 AND 180),
    quota REAL,
    note TEXT,
    blocco_studenti INTEGER NOT NULL DEFAULT 0 CHECK(blocco_studenti IN (0,1)),
    revisione_visibilita INTEGER NOT NULL DEFAULT 0,
    modifica_limite INTEGER
);

-- id -> attivita, autore, nome, blocco_studenti, revisione_visibilita, modifica_limite
CREATE TABLE percorso (
    id TEXT NOT NULL PRIMARY KEY,
    attivita TEXT NOT NULL REFERENCES attivita,
    autore TEXT NOT NULL REFERENCES utente,
    nome TEXT NOT NULL,
    blocco_studenti INTEGER NOT NULL DEFAULT 0 CHECK(blocco_studenti IN (0,1)),
    revisione_visibilita INTEGER NOT NULL DEFAULT 0,
    modifica_limite INTEGER
);

-- percorso, pos -> punto
CREATE TABLE tappa (
    percorso TEXT NOT NULL REFERENCES percorso,
    pos INTEGER NOT NULL CHECK(pos>=1),
    punto TEXT NOT NULL REFERENCES punto,
    PRIMARY KEY(percorso,pos)
);

-- id -> attivita, anno_origine, importatore, fonte, importato_il
CREATE TABLE importazione_storico (
    id TEXT NOT NULL PRIMARY KEY,
    attivita TEXT NOT NULL REFERENCES attivita,
    anno_origine INTEGER NOT NULL,
    importatore TEXT NOT NULL REFERENCES utente,
    fonte TEXT NOT NULL,
    importato_il INTEGER NOT NULL
);

-- id -> versione, istante, inserito_il, lat, lon, quota, punto, note
CREATE TABLE rilievo (
    id TEXT NOT NULL PRIMARY KEY,
    versione TEXT NOT NULL REFERENCES versione,
    istante INTEGER,
    inserito_il INTEGER NOT NULL,
    lat REAL,
    lon REAL,
    quota REAL,
    punto TEXT REFERENCES punto,
    note TEXT,
    CHECK((lat IS NULL)=(lon IS NULL)),
    CHECK(lat BETWEEN -90 AND 90 AND lon BETWEEN -180 AND 180)
);

-- rilievo -> attivita, autore
CREATE TABLE ril_corrente (
    rilievo TEXT NOT NULL PRIMARY KEY REFERENCES rilievo,
    attivita TEXT NOT NULL REFERENCES attivita,
    autore TEXT NOT NULL REFERENCES utente
);

-- rilievo -> importazione_storico, riga, autore_origine, importazione_storico
-- riga -> rilievo, autore_origine
CREATE TABLE storico (
    rilievo TEXT NOT NULL PRIMARY KEY REFERENCES rilievo,
    importazione_storico TEXT NOT NULL REFERENCES importazione_storico,
    riga TEXT NOT NULL,
    autore_origine TEXT,
    UNIQUE(importazione_storico,riga)
);

-- rilievo, parametro -> numero, testo, scelta
CREATE TABLE valore (
    rilievo TEXT NOT NULL REFERENCES rilievo,
    parametro TEXT NOT NULL REFERENCES parametro,
    numero REAL,
    testo TEXT,
    scelta TEXT,
    PRIMARY KEY(rilievo,parametro),
    FOREIGN KEY(parametro,scelta) REFERENCES opzione_parametro,
    CHECK((numero IS NOT NULL)+(testo IS NOT NULL)+(scelta IS NOT NULL)=1),
    CHECK(numero IS NULL OR typeof(numero)='real')
);

-- id -> nome_scientifico
CREATE TABLE specie (
    id TEXT NOT NULL PRIMARY KEY,
    nome_scientifico TEXT NOT NULL
);

-- rilievo, specie -> braun_blanquet
CREATE TABLE presenza (
    rilievo TEXT NOT NULL REFERENCES rilievo,
    specie TEXT NOT NULL REFERENCES specie,
    braun_blanquet TEXT, -- classe di abbondanza e copertura specie vegetale in un'area
    PRIMARY KEY(rilievo,specie)
);

-- id -> attivita, titolo, descrizione, inizio, fine, tutti
CREATE TABLE evento (
    id TEXT NOT NULL PRIMARY KEY,
    attivita TEXT NOT NULL REFERENCES attivita,
    titolo TEXT NOT NULL,
    descrizione TEXT,
    inizio INTEGER NOT NULL,
    fine INTEGER NOT NULL CHECK(fine>inizio),
    tutti INTEGER NOT NULL CHECK(tutti IN (0,1))
);

CREATE TABLE evento_gruppo (
    evento TEXT NOT NULL REFERENCES evento,
    gruppo TEXT NOT NULL REFERENCES gruppo,
    PRIMARY KEY(evento,gruppo)
);

-- id -> a, b, gruppo
-- chat di gruppo: gruppo -> id, a, b
-- chat private: a, b -> id, gruppo
CREATE TABLE chat (
    id TEXT NOT NULL PRIMARY KEY,
    a TEXT REFERENCES utente,
    b TEXT REFERENCES utente,
    gruppo TEXT REFERENCES gruppo,
    CHECK((gruppo IS NOT NULL AND a IS NULL AND b IS NULL) OR
       (gruppo IS NULL AND a IS NOT NULL AND b IS NOT NULL AND a<b)),
    UNIQUE(a,b),
    UNIQUE(gruppo)
);

-- id -> chat, autore, creato, testo
CREATE TABLE messaggio (
    id TEXT NOT NULL PRIMARY KEY,
    chat TEXT NOT NULL REFERENCES chat,
    autore TEXT NOT NULL REFERENCES utente,
    creato INTEGER NOT NULL,
    testo TEXT
);

-- id -> attivita, pubblicatore, titolo, creato
CREATE TABLE materiale (
    id TEXT NOT NULL PRIMARY KEY,
    attivita TEXT REFERENCES attivita,
    pubblicatore TEXT NOT NULL REFERENCES utente,
    titolo TEXT NOT NULL,
    creato INTEGER NOT NULL
);

CREATE TABLE destinatario_utente (
    materiale TEXT NOT NULL REFERENCES materiale,
    utente TEXT NOT NULL REFERENCES utente,
    PRIMARY KEY(materiale,utente)
);

CREATE TABLE destinatario_gruppo (
    materiale TEXT NOT NULL REFERENCES materiale,
    gruppo TEXT NOT NULL REFERENCES gruppo,
    PRIMARY KEY(materiale,gruppo)
);

-- id -> mime, byte_size, percorso_remoto, uri_locale, versione_locale
-- percorso_remoto -> id, mime, byte_size, uri_locale, versione_locale
-- uri_locale -> id, mime, byte_size, percorso_remoto, versione_locale
CREATE TABLE allegato (
    id TEXT NOT NULL PRIMARY KEY,
    mime TEXT NOT NULL,
    byte_size INTEGER NOT NULL CHECK(byte_size>=0),
    percorso_remoto TEXT UNIQUE,
    uri_locale TEXT UNIQUE,
    versione_locale TEXT,
    CHECK((uri_locale IS NULL)=(versione_locale IS NULL))
);

-- id -> allegato, rilievo, punto, specie, messaggio, materiale
-- materiale, allegato -> id, rilievo, punto, specie, messaggio
-- messaggio, allegato -> id, rilievo, punto, specie, materiale
-- punto, allegato -> id, rilievo, specie, messaggio, materiale
-- rilievo, allegato -> id, punto, specie, messaggio, materiale
-- specie, allegato -> id, rilievo, punto, messaggio, materiale
CREATE TABLE collegamento (
    id TEXT NOT NULL PRIMARY KEY,
    allegato TEXT NOT NULL REFERENCES allegato,
    rilievo TEXT REFERENCES rilievo,
    punto TEXT REFERENCES punto,
    specie TEXT REFERENCES specie,
    messaggio TEXT REFERENCES messaggio,
    materiale TEXT REFERENCES materiale,
    CHECK((rilievo IS NOT NULL)+(punto IS NOT NULL)+(specie IS NOT NULL)+(messaggio IS NOT NULL)+(materiale IS NOT NULL)=1),
    UNIQUE(rilievo,allegato),
    UNIQUE(punto,allegato),
    UNIQUE(specie,allegato),
    UNIQUE(messaggio,allegato),
    UNIQUE(materiale,allegato)
);

CREATE TABLE nascosto_punto (
    punto TEXT NOT NULL REFERENCES punto,
    gruppo TEXT NOT NULL REFERENCES gruppo,
    PRIMARY KEY(punto,gruppo)
);

CREATE TABLE nascosto_percorso (
    percorso TEXT NOT NULL REFERENCES percorso,
    gruppo TEXT NOT NULL REFERENCES gruppo,
    PRIMARY KEY(percorso,gruppo)
);

-- id -> uri, area, versione_locale, scaricata
-- uri -> id, area, versione_locale, scaricata
CREATE TABLE mappa_locale (
    id TEXT NOT NULL PRIMARY KEY,
    uri TEXT NOT NULL UNIQUE,
    area TEXT NOT NULL,
    versione_locale TEXT NOT NULL,
    scaricata INTEGER NOT NULL
);

-- per la sincronizzazione, registra la versione remota
-- tipo, oggetto -> versione_server, eliminato_il
CREATE TABLE revisione (
    tipo TEXT NOT NULL,
    oggetto TEXT NOT NULL,
    versione_server INTEGER NOT NULL,
    eliminato_il INTEGER,
    PRIMARY KEY(tipo,oggetto)
);

-- modifiche locali non inviate ancora al server
-- id -> account, tipo, oggetto, rev_locale, base_server, azione, payload, stato, errore
-- account, tipo, oggetto, rev_locale -> id, base_server, azione, payload, stato, errore
CREATE TABLE coda (
    id TEXT NOT NULL PRIMARY KEY,
    account TEXT NOT NULL REFERENCES utente,
    tipo TEXT NOT NULL,
    oggetto TEXT NOT NULL,
    rev_locale INTEGER NOT NULL,
    base_server INTEGER NOT NULL,
    azione TEXT NOT NULL CHECK(azione IN ('put','delete')),
    payload BLOB NOT NULL,
    stato TEXT NOT NULL CHECK(stato IN ('attesa','invio','conflitto','errore')),
    errore TEXT,
    UNIQUE(account,tipo,oggetto,rev_locale)
);

-- rilievo -> gruppo
CREATE TABLE assegnazione (
    rilievo TEXT NOT NULL PRIMARY KEY REFERENCES ril_corrente,
    gruppo TEXT NOT NULL REFERENCES gruppo
);

-- attivita, categoria -> revisione, aggiornata
CREATE TABLE accesso_dati (
    attivita TEXT NOT NULL REFERENCES attivita,
    categoria TEXT NOT NULL,
    revisione INTEGER NOT NULL CHECK(revisione>0),
    aggiornata INTEGER NOT NULL,
    PRIMARY KEY(attivita,categoria)
);

-- fatto per escludere ruoli a dei contenuti
CREATE TABLE divieto_ruolo (
    attivita TEXT NOT NULL,
    categoria TEXT NOT NULL,
    ruolo TEXT NOT NULL CHECK(ruolo IN ('studente','docente')),
    PRIMARY KEY(attivita,categoria,ruolo),
    FOREIGN KEY(attivita,categoria) REFERENCES accesso_dati
);

-- fatto per escludere gruppi a dei contenuti
CREATE TABLE divieto_gruppo (
    gruppo TEXT NOT NULL REFERENCES gruppo,
    categoria TEXT NOT NULL,
    PRIMARY KEY(gruppo,categoria)
);

-- capire a che punto é arrivato il download degli aggiornamenti dal server
-- account, flusso -> tken
CREATE TABLE cursore_sync (
    account TEXT NOT NULL REFERENCES utente,
    flusso TEXT NOT NULL,
    token TEXT NOT NULL,
    PRIMARY KEY(account,flusso)
);

-- test di indici utili
CREATE INDEX idx_chat ON messaggio(chat,creato,id);
CREATE INDEX idx_gruppi ON appartenenza(utente,gruppo);
CREATE INDEX idx_gruppo_rilievo ON assegnazione(gruppo,rilievo);
CREATE INDEX idx_rilievi ON ril_corrente(attivita,autore);
CREATE INDEX idx_autore ON ril_corrente(autore,rilievo);
CREATE INDEX idx_eventi ON evento(attivita,inizio);
CREATE INDEX idx_punti ON punto(attivita);
CREATE INDEX idx_sync ON coda(account,stato);

-- creazione triggers

CREATE TRIGGER fissa_versione BEFORE UPDATE OF versione ON rilievo WHEN OLD.versione<>NEW.versione BEGIN SELECT RAISE(ABORT,'versione immutabile'); END;

CREATE TRIGGER verifica_valore_INSERT BEFORE INSERT ON valore WHEN NOT EXISTS(SELECT 1 FROM rilievo r JOIN parametro p ON p.versione=r.versione WHERE r.id=NEW.rilievo AND p.id=NEW.parametro AND CASE p.tipo WHEN 'numero' THEN NEW.numero IS NOT NULL AND (p.minimo IS NULL OR NEW.numero>=p.minimo) AND (p.massimo IS NULL OR NEW.numero<=p.massimo) WHEN 'testo' THEN length(trim(NEW.testo))>0 ELSE NEW.scelta IS NOT NULL END) BEGIN SELECT RAISE(ABORT,'incoerenza valore'); END;

CREATE TRIGGER verifica_valore_UPDATE BEFORE UPDATE ON valore WHEN NOT EXISTS(SELECT 1 FROM rilievo r JOIN parametro p ON p.versione=r.versione WHERE r.id=NEW.rilievo AND p.id=NEW.parametro AND CASE p.tipo WHEN 'numero' THEN NEW.numero IS NOT NULL AND (p.minimo IS NULL OR NEW.numero>=p.minimo) AND (p.massimo IS NULL OR NEW.numero<=p.massimo) WHEN 'testo' THEN length(trim(NEW.testo))>0 ELSE NEW.scelta IS NOT NULL END) BEGIN SELECT RAISE(ABORT,'incoerenza valore'); END;

CREATE TRIGGER verifica_presenza_INSERT BEFORE INSERT ON presenza WHEN NOT EXISTS(SELECT 1 FROM rilievo r JOIN versione v ON v.id=r.versione JOIN scheda s ON s.id=v.scheda WHERE r.id=NEW.rilievo AND s.disciplina='bot') BEGIN SELECT RAISE(ABORT,'incoerenza presenza'); END;

CREATE TRIGGER verifica_presenza_UPDATE BEFORE UPDATE ON presenza WHEN NOT EXISTS(SELECT 1 FROM rilievo r JOIN versione v ON v.id=r.versione JOIN scheda s ON s.id=v.scheda WHERE r.id=NEW.rilievo AND s.disciplina='bot') BEGIN SELECT RAISE(ABORT,'incoerenza presenza'); END;

CREATE TRIGGER verifica_tappa_INSERT BEFORE INSERT ON tappa WHEN (SELECT attivita FROM percorso WHERE id=NEW.percorso)<>(SELECT attivita FROM punto WHERE id=NEW.punto) BEGIN SELECT RAISE(ABORT,'incoerenza tappa'); END;

CREATE TRIGGER verifica_tappa_UPDATE BEFORE UPDATE ON tappa WHEN (SELECT attivita FROM percorso WHERE id=NEW.percorso)<>(SELECT attivita FROM punto WHERE id=NEW.punto) BEGIN SELECT RAISE(ABORT,'incoerenza tappa'); END;

CREATE TRIGGER verifica_ril_corrente_INSERT BEFORE INSERT ON ril_corrente WHEN EXISTS(SELECT 1 FROM storico WHERE rilievo=NEW.rilievo) BEGIN SELECT RAISE(ABORT,'incoerenza ril_corrente'); END;

CREATE TRIGGER verifica_ril_corrente_UPDATE BEFORE UPDATE ON ril_corrente WHEN EXISTS(SELECT 1 FROM storico WHERE rilievo=NEW.rilievo) BEGIN SELECT RAISE(ABORT,'incoerenza ril_corrente'); END;

CREATE TRIGGER verifica_storico_INSERT BEFORE INSERT ON storico WHEN EXISTS(SELECT 1 FROM ril_corrente WHERE rilievo=NEW.rilievo) BEGIN SELECT RAISE(ABORT,'incoerenza storico'); END;

CREATE TRIGGER verifica_storico_UPDATE BEFORE UPDATE ON storico WHEN EXISTS(SELECT 1 FROM ril_corrente WHERE rilievo=NEW.rilievo) BEGIN SELECT RAISE(ABORT,'incoerenza storico'); END;
CREATE VIEW anomalie AS
SELECT r.id,'origine mancante' AS motivo FROM rilievo r LEFT JOIN contesto c ON c.rilievo=r.id WHERE c.rilievo IS NULL
UNION ALL SELECT r.id,'scheda non abilitata o non pubblicata' FROM rilievo r JOIN contesto c ON c.rilievo=r.id JOIN versione v ON v.id=r.versione WHERE v.pubblicata IS NULL OR NOT EXISTS(SELECT 1 FROM abilitazione_scheda a WHERE a.attivita=c.attivita AND a.versione=r.versione)
UNION ALL SELECT r.id,'punto esterno' FROM rilievo r JOIN contesto c ON c.rilievo=r.id JOIN punto p ON p.id=r.punto WHERE p.attivita<>c.attivita
UNION ALL SELECT r.id,'campo obbligatorio: '||p.codice FROM rilievo r JOIN parametro p ON p.versione=r.versione WHERE p.obbligatorio=1 AND NOT EXISTS(SELECT 1 FROM valore v WHERE v.parametro=p.id AND v.rilievo=r.id)
UNION ALL SELECT r.id,'data assente' FROM rilievo r JOIN ril_corrente c ON c.rilievo=r.id WHERE r.istante IS NULL
UNION ALL SELECT p.id,'tappe non valide' FROM percorso p LEFT JOIN tappa t ON t.percorso=p.id GROUP BY p.id HAVING count(t.pos)<2 OR max(t.pos)<>count(t.pos)
UNION ALL SELECT s.id,'foto assente' FROM specie s WHERE NOT EXISTS(SELECT 1 FROM collegamento f JOIN allegato a ON a.id=f.allegato WHERE f.specie=s.id AND a.mime LIKE 'image/%')
UNION ALL SELECT e.id,'destinatari evento' FROM evento e WHERE e.tutti=EXISTS(SELECT 1 FROM evento_gruppo g WHERE g.evento=e.id)
UNION ALL SELECT e.id,'gruppo esterno' FROM evento e JOIN evento_gruppo g ON g.evento=e.id JOIN gruppo l ON l.id=g.gruppo WHERE l.attivita IS NOT e.attivita
UNION ALL SELECT m.id,'messaggio vuoto' FROM messaggio m WHERE coalesce(trim(m.testo),'')='' AND NOT EXISTS(SELECT 1 FROM collegamento f WHERE f.messaggio=m.id);

CREATE TRIGGER blocca_ril_corrente BEFORE UPDATE OF attivita ON ril_corrente WHEN NEW.attivita IS NOT OLD.attivita BEGIN SELECT RAISE(ABORT,'contesto immutabile'); END;

CREATE TRIGGER blocca_gruppo BEFORE UPDATE OF attivita ON gruppo WHEN NEW.attivita IS NOT OLD.attivita BEGIN SELECT RAISE(ABORT,'contesto immutabile'); END;

CREATE TRIGGER blocca_punto BEFORE UPDATE OF attivita ON punto WHEN NEW.attivita IS NOT OLD.attivita BEGIN SELECT RAISE(ABORT,'contesto immutabile'); END;

CREATE TRIGGER blocca_percorso BEFORE UPDATE OF attivita ON percorso WHEN NEW.attivita IS NOT OLD.attivita BEGIN SELECT RAISE(ABORT,'contesto immutabile'); END;

CREATE TRIGGER controllo_assegnazione_INSERT BEFORE INSERT ON assegnazione WHEN (SELECT attivita FROM ril_corrente WHERE rilievo=NEW.rilievo) IS NOT (SELECT attivita FROM gruppo WHERE id=NEW.gruppo) BEGIN SELECT RAISE(ABORT,'contesto errato'); END;

CREATE TRIGGER controllo_divieto_gruppo_INSERT BEFORE INSERT ON divieto_gruppo WHEN NOT EXISTS(SELECT 1 FROM gruppo g JOIN accesso_dati p ON p.attivita=g.attivita WHERE g.id=NEW.gruppo AND p.categoria=NEW.categoria) BEGIN SELECT RAISE(ABORT,'contesto errato'); END;

CREATE TRIGGER controllo_assegnazione_UPDATE BEFORE UPDATE ON assegnazione WHEN (SELECT attivita FROM ril_corrente WHERE rilievo=NEW.rilievo) IS NOT (SELECT attivita FROM gruppo WHERE id=NEW.gruppo) BEGIN SELECT RAISE(ABORT,'contesto errato'); END;

CREATE TRIGGER controllo_divieto_gruppo_UPDATE BEFORE UPDATE ON divieto_gruppo WHEN NOT EXISTS(SELECT 1 FROM gruppo g JOIN accesso_dati p ON p.attivita=g.attivita WHERE g.id=NEW.gruppo AND p.categoria=NEW.categoria) BEGIN SELECT RAISE(ABORT,'contesto errato'); END;

CREATE TRIGGER accesso_dati_DELETE BEFORE DELETE ON accesso_dati WHEN EXISTS(SELECT 1 FROM divieto_gruppo d JOIN gruppo g ON g.id=d.gruppo WHERE g.attivita=OLD.attivita AND d.categoria=OLD.categoria) BEGIN SELECT RAISE(ABORT,'accesso_dati in uso'); END;

CREATE TRIGGER accesso_dati_UPDATE BEFORE UPDATE OF attivita,categoria ON accesso_dati WHEN EXISTS(SELECT 1 FROM divieto_gruppo d JOIN gruppo g ON g.id=d.gruppo WHERE g.attivita=OLD.attivita AND d.categoria=OLD.categoria) BEGIN SELECT RAISE(ABORT,'accesso_dati in uso'); END;

CREATE TRIGGER congela_parametro_INSERT BEFORE INSERT ON parametro WHEN EXISTS(SELECT 1 FROM versione WHERE id=NEW.versione AND pubblicata IS NOT NULL) BEGIN SELECT RAISE(ABORT,'versione pubblicata'); END;

CREATE TRIGGER congela_parametro_UPDATE BEFORE UPDATE ON parametro WHEN EXISTS(SELECT 1 FROM versione WHERE id=OLD.versione AND pubblicata IS NOT NULL) OR EXISTS(SELECT 1 FROM versione WHERE id=NEW.versione AND pubblicata IS NOT NULL) BEGIN SELECT RAISE(ABORT,'versione pubblicata'); END;

CREATE TRIGGER congela_parametro_DELETE BEFORE DELETE ON parametro WHEN EXISTS(SELECT 1 FROM versione WHERE id=OLD.versione AND pubblicata IS NOT NULL) BEGIN SELECT RAISE(ABORT,'versione pubblicata'); END;

CREATE TRIGGER congela_opzione_parametro_INSERT BEFORE INSERT ON opzione_parametro WHEN EXISTS(SELECT 1 FROM versione WHERE id=(SELECT versione FROM parametro WHERE id=NEW.parametro) AND pubblicata IS NOT NULL) BEGIN SELECT RAISE(ABORT,'versione pubblicata'); END;

CREATE TRIGGER congela_opzione_parametro_UPDATE BEFORE UPDATE ON opzione_parametro WHEN EXISTS(SELECT 1 FROM versione WHERE id=(SELECT versione FROM parametro WHERE id=OLD.parametro) AND pubblicata IS NOT NULL) OR EXISTS(SELECT 1 FROM versione WHERE id=(SELECT versione FROM parametro WHERE id=NEW.parametro) AND pubblicata IS NOT NULL) BEGIN SELECT RAISE(ABORT,'versione pubblicata'); END;

CREATE TRIGGER congela_opzione_parametro_DELETE BEFORE DELETE ON opzione_parametro WHEN EXISTS(SELECT 1 FROM versione WHERE id=(SELECT versione FROM parametro WHERE id=OLD.parametro) AND pubblicata IS NOT NULL) BEGIN SELECT RAISE(ABORT,'versione pubblicata'); END;

CREATE TRIGGER blocca_versione BEFORE UPDATE ON versione WHEN OLD.pubblicata IS NOT NULL BEGIN SELECT RAISE(ABORT,'versione pubblicata'); END;

CREATE TRIGGER blocca_disciplina BEFORE UPDATE OF disciplina ON scheda WHEN EXISTS(SELECT 1 FROM versione WHERE scheda=OLD.id AND pubblicata IS NOT NULL) BEGIN SELECT RAISE(ABORT,'disciplina pubblicata'); END;

CREATE TRIGGER ambito_nascosto_punto_INSERT BEFORE INSERT ON nascosto_punto
 WHEN (SELECT attivita FROM gruppo WHERE id=NEW.gruppo) IS NOT (SELECT attivita FROM punto WHERE id=NEW.punto)
 BEGIN SELECT RAISE(ABORT,'gruppo non valido'); END;

CREATE TRIGGER ambito_nascosto_punto_UPDATE BEFORE UPDATE ON nascosto_punto
 WHEN (SELECT attivita FROM gruppo WHERE id=NEW.gruppo) IS NOT (SELECT attivita FROM punto WHERE id=NEW.punto)
 BEGIN SELECT RAISE(ABORT,'gruppo non valido'); END;

CREATE TRIGGER ambito_nascosto_percorso_INSERT BEFORE INSERT ON nascosto_percorso
 WHEN (SELECT attivita FROM gruppo WHERE id=NEW.gruppo) IS NOT (SELECT attivita FROM percorso WHERE id=NEW.percorso)
 BEGIN SELECT RAISE(ABORT,'gruppo non valido'); END;

CREATE TRIGGER ambito_nascosto_percorso_UPDATE BEFORE UPDATE ON nascosto_percorso
 WHEN (SELECT attivita FROM gruppo WHERE id=NEW.gruppo) IS NOT (SELECT attivita FROM percorso WHERE id=NEW.percorso)
 BEGIN SELECT RAISE(ABORT,'gruppo non valido'); END;

CREATE TRIGGER ambito_evento_gruppo_INSERT BEFORE INSERT ON evento_gruppo
 WHEN (SELECT attivita FROM gruppo WHERE id=NEW.gruppo) IS NOT (SELECT attivita FROM evento WHERE id=NEW.evento)
 BEGIN SELECT RAISE(ABORT,'gruppo non valido'); END;

CREATE TRIGGER ambito_evento_gruppo_UPDATE BEFORE UPDATE ON evento_gruppo
 WHEN (SELECT attivita FROM gruppo WHERE id=NEW.gruppo) IS NOT (SELECT attivita FROM evento WHERE id=NEW.evento)
 BEGIN SELECT RAISE(ABORT,'gruppo non valido'); END;

CREATE TRIGGER blocca_chat BEFORE UPDATE OF a,b,gruppo ON chat
 WHEN OLD.a IS NOT NEW.a OR OLD.b IS NOT NEW.b OR OLD.gruppo IS NOT NEW.gruppo
 BEGIN SELECT RAISE(ABORT,'destinatari chat immutabili'); END;

CREATE TRIGGER blocca_evento BEFORE UPDATE OF attivita ON evento WHEN NEW.attivita IS NOT OLD.attivita
 BEGIN SELECT RAISE(ABORT,'evento di altra attivita'); END;
COMMIT;
