BEGIN;

-- Schema adattato da SQLite a PostgreSQL 18.
-- PRAGMA foreign_keys non è necessario: PostgreSQL applica i vincoli FK.

CREATE TABLE utente (
    uid TEXT NOT NULL PRIMARY KEY,
    username TEXT NOT NULL UNIQUE,
    nome TEXT NOT NULL,
    cognome TEXT NOT NULL,
    ruolo TEXT NOT NULL CHECK (ruolo IN ('studente','docente'))
);

CREATE TABLE contatto (
    uid TEXT NOT NULL PRIMARY KEY REFERENCES utente(uid),
    email TEXT NOT NULL UNIQUE,
    telefono TEXT
);

CREATE TABLE attivita (
    id TEXT NOT NULL PRIMARY KEY,
    docente TEXT NOT NULL REFERENCES utente(uid),
    titolo TEXT NOT NULL,
    anno INTEGER NOT NULL,
    inizio INTEGER NOT NULL,
    fine INTEGER NOT NULL CHECK (fine >= inizio),
    stato TEXT NOT NULL
);

CREATE TABLE gruppo (
    id TEXT NOT NULL PRIMARY KEY,
    nome TEXT NOT NULL,
    attivita TEXT REFERENCES attivita(id)
);

CREATE TABLE appartenenza (
    gruppo TEXT NOT NULL REFERENCES gruppo(id),
    utente TEXT NOT NULL REFERENCES utente(uid),
    PRIMARY KEY (gruppo, utente)
);

CREATE TABLE scheda (
    id TEXT NOT NULL PRIMARY KEY,
    nome TEXT NOT NULL,
    disciplina TEXT NOT NULL CHECK (disciplina IN ('geo','chim','bot'))
);

CREATE TABLE versione (
    id TEXT NOT NULL PRIMARY KEY,
    scheda TEXT NOT NULL REFERENCES scheda(id),
    numero INTEGER NOT NULL CHECK (numero > 0),
    pubblicata INTEGER,
    UNIQUE (scheda, numero)
);

CREATE TABLE abilitazione_scheda (
    attivita TEXT NOT NULL REFERENCES attivita(id),
    versione TEXT NOT NULL REFERENCES versione(id),
    PRIMARY KEY (attivita, versione)
);

CREATE TABLE parametro (
    id TEXT NOT NULL PRIMARY KEY,
    versione TEXT NOT NULL REFERENCES versione(id),
    codice TEXT NOT NULL,
    etichetta TEXT NOT NULL,
    tipo TEXT NOT NULL CHECK (tipo IN ('numero','testo','scelta')),
    unita TEXT,
    obbligatorio INTEGER NOT NULL CHECK (obbligatorio IN (0,1)),
    minimo REAL,
    massimo REAL,
    CHECK (minimo <= massimo),
    UNIQUE (versione, codice)
);

CREATE TABLE opzione_parametro (
    parametro TEXT NOT NULL REFERENCES parametro(id),
    codice TEXT NOT NULL,
    etichetta TEXT NOT NULL,
    PRIMARY KEY (parametro, codice)
);

CREATE TABLE punto (
    id TEXT NOT NULL PRIMARY KEY,
    attivita TEXT NOT NULL REFERENCES attivita(id),
    autore TEXT NOT NULL REFERENCES utente(uid),
    nome TEXT NOT NULL,
    lat REAL NOT NULL CHECK (lat BETWEEN -90 AND 90),
    lon REAL NOT NULL CHECK (lon BETWEEN -180 AND 180),
    quota REAL,
    note TEXT,
    blocco_studenti INTEGER NOT NULL DEFAULT 0 CHECK (blocco_studenti IN (0,1)),
    revisione_visibilita INTEGER NOT NULL DEFAULT 0,
    modifica_limite INTEGER
);

CREATE TABLE percorso (
    id TEXT NOT NULL PRIMARY KEY,
    attivita TEXT NOT NULL REFERENCES attivita(id),
    autore TEXT NOT NULL REFERENCES utente(uid),
    nome TEXT NOT NULL,
    blocco_studenti INTEGER NOT NULL DEFAULT 0 CHECK (blocco_studenti IN (0,1)),
    revisione_visibilita INTEGER NOT NULL DEFAULT 0,
    modifica_limite INTEGER
);

CREATE TABLE tappa (
    percorso TEXT NOT NULL REFERENCES percorso(id),
    pos INTEGER NOT NULL CHECK (pos >= 1),
    punto TEXT NOT NULL REFERENCES punto(id),
    PRIMARY KEY (percorso, pos)
);

CREATE TABLE importazione_storico (
    id TEXT NOT NULL PRIMARY KEY,
    attivita TEXT NOT NULL REFERENCES attivita(id),
    anno_origine INTEGER NOT NULL,
    importatore TEXT NOT NULL REFERENCES utente(uid),
    fonte TEXT NOT NULL,
    importato_il INTEGER NOT NULL
);

CREATE TABLE rilievo (
    id TEXT NOT NULL PRIMARY KEY,
    versione TEXT NOT NULL REFERENCES versione(id),
    istante INTEGER,
    inserito_il INTEGER NOT NULL,
    lat REAL,
    lon REAL,
    quota REAL,
    punto TEXT REFERENCES punto(id),
    note TEXT,
    CHECK ((lat IS NULL) = (lon IS NULL)),
    CHECK (lat IS NULL OR lat BETWEEN -90 AND 90),
    CHECK (lon IS NULL OR lon BETWEEN -180 AND 180)
);

CREATE TABLE ril_corrente (
    rilievo TEXT NOT NULL PRIMARY KEY REFERENCES rilievo(id),
    attivita TEXT NOT NULL REFERENCES attivita(id),
    autore TEXT NOT NULL REFERENCES utente(uid)
);

CREATE TABLE storico (
    rilievo TEXT NOT NULL PRIMARY KEY REFERENCES rilievo(id),
    importazione_storico TEXT NOT NULL REFERENCES importazione_storico(id),
    riga TEXT NOT NULL,
    autore_origine TEXT,
    UNIQUE (importazione_storico, riga)
);

CREATE TABLE valore (
    rilievo TEXT NOT NULL REFERENCES rilievo(id),
    parametro TEXT NOT NULL REFERENCES parametro(id),
    numero REAL,
    testo TEXT,
    scelta TEXT,
    PRIMARY KEY (rilievo, parametro),
    FOREIGN KEY (parametro, scelta) REFERENCES opzione_parametro(parametro, codice),
    CHECK (
        (CASE WHEN numero IS NOT NULL THEN 1 ELSE 0 END) +
        (CASE WHEN testo IS NOT NULL THEN 1 ELSE 0 END) +
        (CASE WHEN scelta IS NOT NULL THEN 1 ELSE 0 END) = 1
    )
);

CREATE TABLE specie (
    id TEXT NOT NULL PRIMARY KEY,
    nome_scientifico TEXT NOT NULL
);

CREATE TABLE presenza (
    rilievo TEXT NOT NULL REFERENCES rilievo(id),
    specie TEXT NOT NULL REFERENCES specie(id),
    braun_blanquet TEXT,
    PRIMARY KEY (rilievo, specie)
);

CREATE TABLE evento (
    id TEXT NOT NULL PRIMARY KEY,
    attivita TEXT NOT NULL REFERENCES attivita(id),
    titolo TEXT NOT NULL,
    descrizione TEXT,
    inizio INTEGER NOT NULL,
    fine INTEGER NOT NULL CHECK (fine > inizio),
    tutti INTEGER NOT NULL CHECK (tutti IN (0,1))
);

CREATE TABLE evento_gruppo (
    evento TEXT NOT NULL REFERENCES evento(id),
    gruppo TEXT NOT NULL REFERENCES gruppo(id),
    PRIMARY KEY (evento, gruppo)
);

CREATE TABLE chat (
    id TEXT NOT NULL PRIMARY KEY,
    a TEXT REFERENCES utente(uid),
    b TEXT REFERENCES utente(uid),
    gruppo TEXT REFERENCES gruppo(id),
    CHECK (
        (gruppo IS NOT NULL AND a IS NULL AND b IS NULL) OR
        (gruppo IS NULL AND a IS NOT NULL AND b IS NOT NULL AND a < b)
    ),
    UNIQUE (a,b),
    UNIQUE (gruppo)
);

CREATE TABLE messaggio (
    id TEXT NOT NULL PRIMARY KEY,
    chat TEXT NOT NULL REFERENCES chat(id),
    autore TEXT NOT NULL REFERENCES utente(uid),
    creato INTEGER NOT NULL,
    testo TEXT
);

CREATE TABLE materiale (
    id TEXT NOT NULL PRIMARY KEY,
    attivita TEXT REFERENCES attivita(id),
    pubblicatore TEXT NOT NULL REFERENCES utente(uid),
    titolo TEXT NOT NULL,
    creato INTEGER NOT NULL
);

CREATE TABLE destinatario_utente (
    materiale TEXT NOT NULL REFERENCES materiale(id),
    utente TEXT NOT NULL REFERENCES utente(uid),
    PRIMARY KEY (materiale, utente)
);

CREATE TABLE destinatario_gruppo (
    materiale TEXT NOT NULL REFERENCES materiale(id),
    gruppo TEXT NOT NULL REFERENCES gruppo(id),
    PRIMARY KEY (materiale, gruppo)
);

CREATE TABLE allegato (
    id TEXT NOT NULL PRIMARY KEY,
    mime TEXT NOT NULL,
    byte_size INTEGER NOT NULL CHECK (byte_size >= 0),
    percorso_remoto TEXT UNIQUE,
    uri_locale TEXT UNIQUE,
    versione_locale TEXT,
    CHECK ((uri_locale IS NULL) = (versione_locale IS NULL))
);

CREATE TABLE collegamento (
    id TEXT NOT NULL PRIMARY KEY,
    allegato TEXT NOT NULL REFERENCES allegato(id),
    rilievo TEXT REFERENCES rilievo(id),
    punto TEXT REFERENCES punto(id),
    specie TEXT REFERENCES specie(id),
    messaggio TEXT REFERENCES messaggio(id),
    materiale TEXT REFERENCES materiale(id),
    CHECK (
        (CASE WHEN rilievo IS NOT NULL THEN 1 ELSE 0 END) +
        (CASE WHEN punto IS NOT NULL THEN 1 ELSE 0 END) +
        (CASE WHEN specie IS NOT NULL THEN 1 ELSE 0 END) +
        (CASE WHEN messaggio IS NOT NULL THEN 1 ELSE 0 END) +
        (CASE WHEN materiale IS NOT NULL THEN 1 ELSE 0 END) = 1
    ),
    UNIQUE (rilievo, allegato),
    UNIQUE (punto, allegato),
    UNIQUE (specie, allegato),
    UNIQUE (messaggio, allegato),
    UNIQUE (materiale, allegato)
);

CREATE TABLE nascosto_punto (
    punto TEXT NOT NULL REFERENCES punto(id),
    gruppo TEXT NOT NULL REFERENCES gruppo(id),
    PRIMARY KEY (punto, gruppo)
);

CREATE TABLE nascosto_percorso (
    percorso TEXT NOT NULL REFERENCES percorso(id),
    gruppo TEXT NOT NULL REFERENCES gruppo(id),
    PRIMARY KEY (percorso, gruppo)
);

CREATE TABLE mappa_locale (
    id TEXT NOT NULL PRIMARY KEY,
    uri TEXT NOT NULL UNIQUE,
    area TEXT NOT NULL,
    versione_locale TEXT NOT NULL,
    scaricata INTEGER NOT NULL
);

CREATE TABLE revisione (
    tipo TEXT NOT NULL,
    oggetto TEXT NOT NULL,
    versione_server INTEGER NOT NULL,
    eliminato_il INTEGER,
    PRIMARY KEY (tipo, oggetto)
);

CREATE TABLE coda (
    id TEXT NOT NULL PRIMARY KEY,
    account TEXT NOT NULL REFERENCES utente(uid),
    tipo TEXT NOT NULL,
    oggetto TEXT NOT NULL,
    rev_locale INTEGER NOT NULL,
    base_server INTEGER NOT NULL,
    azione TEXT NOT NULL CHECK (azione IN ('put','delete')),
    payload BYTEA NOT NULL,
    stato TEXT NOT NULL CHECK (stato IN ('attesa','invio','conflitto','errore')),
    errore TEXT,
    UNIQUE (account, tipo, oggetto, rev_locale)
);

CREATE TABLE assegnazione (
    rilievo TEXT NOT NULL PRIMARY KEY REFERENCES ril_corrente(rilievo),
    gruppo TEXT NOT NULL REFERENCES gruppo(id)
);

CREATE TABLE accesso_dati (
    attivita TEXT NOT NULL REFERENCES attivita(id),
    categoria TEXT NOT NULL,
    revisione INTEGER NOT NULL CHECK (revisione > 0),
    aggiornata INTEGER NOT NULL,
    PRIMARY KEY (attivita, categoria)
);

CREATE TABLE divieto_ruolo (
    attivita TEXT NOT NULL,
    categoria TEXT NOT NULL,
    ruolo TEXT NOT NULL CHECK (ruolo IN ('studente','docente')),
    PRIMARY KEY (attivita, categoria, ruolo),
    FOREIGN KEY (attivita, categoria) REFERENCES accesso_dati(attivita, categoria)
);

CREATE TABLE divieto_gruppo (
    gruppo TEXT NOT NULL REFERENCES gruppo(id),
    categoria TEXT NOT NULL,
    PRIMARY KEY (gruppo, categoria)
);

CREATE TABLE cursore_sync (
    account TEXT NOT NULL REFERENCES utente(uid),
    flusso TEXT NOT NULL,
    token TEXT NOT NULL,
    PRIMARY KEY (account, flusso)
);

CREATE INDEX idx_chat ON messaggio(chat, creato, id);
CREATE INDEX idx_gruppi ON appartenenza(utente, gruppo);
CREATE INDEX idx_gruppo_rilievo ON assegnazione(gruppo, rilievo);
CREATE INDEX idx_rilievi ON ril_corrente(attivita, autore);
CREATE INDEX idx_autore ON ril_corrente(autore, rilievo);
CREATE INDEX idx_eventi ON evento(attivita, inizio);
CREATE INDEX idx_punti ON punto(attivita);
CREATE INDEX idx_sync ON coda(account, stato);

-- Funzione comune ai trigger di controllo.
CREATE OR REPLACE FUNCTION controlla_regole_app()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    attivita_a TEXT;
    attivita_b TEXT;
    tipo_parametro TEXT;
    minimo_parametro REAL;
    massimo_parametro REAL;
BEGIN
    CASE TG_NAME
    WHEN 'fissa_versione' THEN
        IF OLD.versione IS DISTINCT FROM NEW.versione THEN
            RAISE EXCEPTION 'versione immutabile';
        END IF;

    WHEN 'verifica_valore_insert', 'verifica_valore_update' THEN
        SELECT p.tipo, p.minimo, p.massimo
          INTO tipo_parametro, minimo_parametro, massimo_parametro
          FROM rilievo r
          JOIN parametro p ON p.versione = r.versione
         WHERE r.id = NEW.rilievo AND p.id = NEW.parametro;

        IF NOT FOUND OR
           (tipo_parametro = 'numero' AND
             (NEW.numero IS NULL OR
              (minimo_parametro IS NOT NULL AND NEW.numero < minimo_parametro) OR
              (massimo_parametro IS NOT NULL AND NEW.numero > massimo_parametro))) OR
           (tipo_parametro = 'testo' AND
             (NEW.testo IS NULL OR btrim(NEW.testo) = '')) OR
           (tipo_parametro = 'scelta' AND NEW.scelta IS NULL) THEN
            RAISE EXCEPTION 'incoerenza valore';
        END IF;

    WHEN 'verifica_presenza_insert', 'verifica_presenza_update' THEN
        IF NOT EXISTS (
            SELECT 1
              FROM rilievo r
              JOIN versione v ON v.id = r.versione
              JOIN scheda s ON s.id = v.scheda
             WHERE r.id = NEW.rilievo AND s.disciplina = 'bot'
        ) THEN
            RAISE EXCEPTION 'incoerenza presenza';
        END IF;

    WHEN 'verifica_tappa_insert', 'verifica_tappa_update' THEN
        SELECT attivita INTO attivita_a FROM percorso WHERE id = NEW.percorso;
        SELECT attivita INTO attivita_b FROM punto WHERE id = NEW.punto;
        IF attivita_a IS DISTINCT FROM attivita_b THEN
            RAISE EXCEPTION 'incoerenza tappa';
        END IF;

    WHEN 'verifica_ril_corrente_insert', 'verifica_ril_corrente_update' THEN
        IF EXISTS (SELECT 1 FROM storico WHERE rilievo = NEW.rilievo) THEN
            RAISE EXCEPTION 'incoerenza ril_corrente';
        END IF;

    WHEN 'verifica_storico_insert', 'verifica_storico_update' THEN
        IF EXISTS (SELECT 1 FROM ril_corrente WHERE rilievo = NEW.rilievo) THEN
            RAISE EXCEPTION 'incoerenza storico';
        END IF;

    WHEN 'blocca_ril_corrente' THEN
        IF NEW.attivita IS DISTINCT FROM OLD.attivita THEN
            RAISE EXCEPTION 'contesto immutabile';
        END IF;

    WHEN 'blocca_gruppo' THEN
        IF NEW.attivita IS DISTINCT FROM OLD.attivita THEN
            RAISE EXCEPTION 'contesto immutabile';
        END IF;

    WHEN 'blocca_punto' THEN
        IF NEW.attivita IS DISTINCT FROM OLD.attivita THEN
            RAISE EXCEPTION 'contesto immutabile';
        END IF;

    WHEN 'blocca_percorso' THEN
        IF NEW.attivita IS DISTINCT FROM OLD.attivita THEN
            RAISE EXCEPTION 'contesto immutabile';
        END IF;

    WHEN 'controllo_assegnazione_insert', 'controllo_assegnazione_update' THEN
        SELECT attivita INTO attivita_a FROM ril_corrente WHERE rilievo = NEW.rilievo;
        SELECT attivita INTO attivita_b FROM gruppo WHERE id = NEW.gruppo;
        IF attivita_a IS DISTINCT FROM attivita_b THEN
            RAISE EXCEPTION 'contesto errato';
        END IF;

    WHEN 'controllo_divieto_gruppo_insert', 'controllo_divieto_gruppo_update' THEN
        IF NOT EXISTS (
            SELECT 1
              FROM gruppo g
              JOIN accesso_dati p ON p.attivita = g.attivita
             WHERE g.id = NEW.gruppo AND p.categoria = NEW.categoria
        ) THEN
            RAISE EXCEPTION 'contesto errato';
        END IF;

    WHEN 'accesso_dati_delete' THEN
        IF EXISTS (
            SELECT 1
              FROM divieto_gruppo d
              JOIN gruppo g ON g.id = d.gruppo
             WHERE g.attivita = OLD.attivita AND d.categoria = OLD.categoria
        ) THEN
            RAISE EXCEPTION 'accesso_dati in uso';
        END IF;

    WHEN 'accesso_dati_update' THEN
        IF (NEW.attivita, NEW.categoria) IS DISTINCT FROM (OLD.attivita, OLD.categoria)
           AND EXISTS (
                SELECT 1
                  FROM divieto_gruppo d
                  JOIN gruppo g ON g.id = d.gruppo
                 WHERE g.attivita = OLD.attivita AND d.categoria = OLD.categoria
           ) THEN
            RAISE EXCEPTION 'accesso_dati in uso';
        END IF;

    WHEN 'congela_parametro_insert' THEN
        IF EXISTS (SELECT 1 FROM versione WHERE id = NEW.versione AND pubblicata IS NOT NULL) THEN
            RAISE EXCEPTION 'versione pubblicata';
        END IF;

    WHEN 'congela_parametro_update' THEN
        IF EXISTS (SELECT 1 FROM versione WHERE id = OLD.versione AND pubblicata IS NOT NULL)
           OR EXISTS (SELECT 1 FROM versione WHERE id = NEW.versione AND pubblicata IS NOT NULL) THEN
            RAISE EXCEPTION 'versione pubblicata';
        END IF;

    WHEN 'congela_parametro_delete' THEN
        IF EXISTS (SELECT 1 FROM versione WHERE id = OLD.versione AND pubblicata IS NOT NULL) THEN
            RAISE EXCEPTION 'versione pubblicata';
        END IF;

    WHEN 'congela_opzione_parametro_insert' THEN
        IF EXISTS (
            SELECT 1 FROM parametro p JOIN versione v ON v.id = p.versione
             WHERE p.id = NEW.parametro AND v.pubblicata IS NOT NULL
        ) THEN
            RAISE EXCEPTION 'versione pubblicata';
        END IF;

    WHEN 'congela_opzione_parametro_update' THEN
        IF EXISTS (
            SELECT 1 FROM parametro p JOIN versione v ON v.id = p.versione
             WHERE p.id = OLD.parametro AND v.pubblicata IS NOT NULL
        ) OR EXISTS (
            SELECT 1 FROM parametro p JOIN versione v ON v.id = p.versione
             WHERE p.id = NEW.parametro AND v.pubblicata IS NOT NULL
        ) THEN
            RAISE EXCEPTION 'versione pubblicata';
        END IF;

    WHEN 'congela_opzione_parametro_delete' THEN
        IF EXISTS (
            SELECT 1 FROM parametro p JOIN versione v ON v.id = p.versione
             WHERE p.id = OLD.parametro AND v.pubblicata IS NOT NULL
        ) THEN
            RAISE EXCEPTION 'versione pubblicata';
        END IF;

    WHEN 'blocca_versione' THEN
        IF OLD.pubblicata IS NOT NULL THEN
            RAISE EXCEPTION 'versione pubblicata';
        END IF;

    WHEN 'blocca_disciplina' THEN
        IF EXISTS (SELECT 1 FROM versione WHERE scheda = OLD.id AND pubblicata IS NOT NULL) THEN
            RAISE EXCEPTION 'disciplina pubblicata';
        END IF;

    WHEN 'ambito_nascosto_punto_insert', 'ambito_nascosto_punto_update' THEN
        SELECT attivita INTO attivita_a FROM gruppo WHERE id = NEW.gruppo;
        SELECT attivita INTO attivita_b FROM punto WHERE id = NEW.punto;
        IF attivita_a IS DISTINCT FROM attivita_b THEN
            RAISE EXCEPTION 'gruppo non valido';
        END IF;

    WHEN 'ambito_nascosto_percorso_insert', 'ambito_nascosto_percorso_update' THEN
        SELECT attivita INTO attivita_a FROM gruppo WHERE id = NEW.gruppo;
        SELECT attivita INTO attivita_b FROM percorso WHERE id = NEW.percorso;
        IF attivita_a IS DISTINCT FROM attivita_b THEN
            RAISE EXCEPTION 'gruppo non valido';
        END IF;

    WHEN 'ambito_evento_gruppo_insert', 'ambito_evento_gruppo_update' THEN
        SELECT attivita INTO attivita_a FROM gruppo WHERE id = NEW.gruppo;
        SELECT attivita INTO attivita_b FROM evento WHERE id = NEW.evento;
        IF attivita_a IS DISTINCT FROM attivita_b THEN
            RAISE EXCEPTION 'gruppo non valido';
        END IF;

    WHEN 'blocca_chat' THEN
        IF OLD.a IS DISTINCT FROM NEW.a OR OLD.b IS DISTINCT FROM NEW.b OR
           OLD.gruppo IS DISTINCT FROM NEW.gruppo THEN
            RAISE EXCEPTION 'destinatari chat immutabili';
        END IF;

    WHEN 'blocca_evento' THEN
        IF NEW.attivita IS DISTINCT FROM OLD.attivita THEN
            RAISE EXCEPTION 'evento di altra attivita';
        END IF;
    END CASE;

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    RETURN NEW;
END;
$$;

-- Trigger: rilievi e valori
CREATE TRIGGER fissa_versione BEFORE UPDATE OF versione ON rilievo
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER verifica_valore_insert BEFORE INSERT ON valore
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER verifica_valore_update BEFORE UPDATE ON valore
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER verifica_presenza_insert BEFORE INSERT ON presenza
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER verifica_presenza_update BEFORE UPDATE ON presenza
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER verifica_tappa_insert BEFORE INSERT ON tappa
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER verifica_tappa_update BEFORE UPDATE ON tappa
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER verifica_ril_corrente_insert BEFORE INSERT ON ril_corrente
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER verifica_ril_corrente_update BEFORE UPDATE ON ril_corrente
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER verifica_storico_insert BEFORE INSERT ON storico
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER verifica_storico_update BEFORE UPDATE ON storico
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

-- Trigger: immutabilità dei contesti
CREATE TRIGGER blocca_ril_corrente BEFORE UPDATE OF attivita ON ril_corrente
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER blocca_gruppo BEFORE UPDATE OF attivita ON gruppo
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER blocca_punto BEFORE UPDATE OF attivita ON punto
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER blocca_percorso BEFORE UPDATE OF attivita ON percorso
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER controllo_assegnazione_insert BEFORE INSERT ON assegnazione
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER controllo_assegnazione_update BEFORE UPDATE ON assegnazione
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER controllo_divieto_gruppo_insert BEFORE INSERT ON divieto_gruppo
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER controllo_divieto_gruppo_update BEFORE UPDATE ON divieto_gruppo
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER accesso_dati_delete BEFORE DELETE ON accesso_dati
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER accesso_dati_update BEFORE UPDATE OF attivita, categoria ON accesso_dati
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER congela_parametro_insert BEFORE INSERT ON parametro
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER congela_parametro_update BEFORE UPDATE ON parametro
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER congela_parametro_delete BEFORE DELETE ON parametro
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER congela_opzione_parametro_insert BEFORE INSERT ON opzione_parametro
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER congela_opzione_parametro_update BEFORE UPDATE ON opzione_parametro
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER congela_opzione_parametro_delete BEFORE DELETE ON opzione_parametro
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER blocca_versione BEFORE UPDATE ON versione
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER blocca_disciplina BEFORE UPDATE OF disciplina ON scheda
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER ambito_nascosto_punto_insert BEFORE INSERT ON nascosto_punto
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER ambito_nascosto_punto_update BEFORE UPDATE ON nascosto_punto
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER ambito_nascosto_percorso_insert BEFORE INSERT ON nascosto_percorso
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER ambito_nascosto_percorso_update BEFORE UPDATE ON nascosto_percorso
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER ambito_evento_gruppo_insert BEFORE INSERT ON evento_gruppo
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER ambito_evento_gruppo_update BEFORE UPDATE ON evento_gruppo
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

CREATE TRIGGER blocca_chat BEFORE UPDATE OF a, b, gruppo ON chat
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();
CREATE TRIGGER blocca_evento BEFORE UPDATE OF attivita ON evento
FOR EACH ROW EXECUTE FUNCTION controlla_regole_app();

-- Vista di controllo. Nel file SQLite era indicata la tabella "contesto",
-- che non esiste nello schema: qui si usa ril_corrente (rilievi attuali).
CREATE VIEW anomalie AS
SELECT r.id, 'origine mancante' AS motivo
  FROM rilievo r
  LEFT JOIN ril_corrente c ON c.rilievo = r.id
 WHERE c.rilievo IS NULL
UNION ALL
SELECT r.id, 'scheda non abilitata o non pubblicata'
  FROM rilievo r
  JOIN ril_corrente c ON c.rilievo = r.id
  JOIN versione v ON v.id = r.versione
 WHERE v.pubblicata IS NULL
    OR NOT EXISTS (
        SELECT 1 FROM abilitazione_scheda a
         WHERE a.attivita = c.attivita AND a.versione = r.versione
    )
UNION ALL
SELECT r.id, 'punto esterno'
  FROM rilievo r
  JOIN ril_corrente c ON c.rilievo = r.id
  JOIN punto p ON p.id = r.punto
 WHERE p.attivita <> c.attivita
UNION ALL
SELECT r.id, 'campo obbligatorio: ' || p.codice
  FROM rilievo r
  JOIN parametro p ON p.versione = r.versione
 WHERE p.obbligatorio = 1
   AND NOT EXISTS (
       SELECT 1 FROM valore v
        WHERE v.parametro = p.id AND v.rilievo = r.id
   )
UNION ALL
SELECT r.id, 'data assente'
  FROM rilievo r
  JOIN ril_corrente c ON c.rilievo = r.id
 WHERE r.istante IS NULL
UNION ALL
SELECT p.id, 'tappe non valide'
  FROM percorso p
  LEFT JOIN tappa t ON t.percorso = p.id
 GROUP BY p.id
HAVING count(t.pos) < 2 OR max(t.pos) <> count(t.pos)
UNION ALL
SELECT s.id, 'foto assente'
  FROM specie s
 WHERE NOT EXISTS (
       SELECT 1 FROM collegamento f
       JOIN allegato a ON a.id = f.allegato
       WHERE f.specie = s.id AND a.mime LIKE 'image/%'
 )
UNION ALL
SELECT e.id, 'destinatari evento'
  FROM evento e
 WHERE e.tutti = CASE WHEN EXISTS (
       SELECT 1 FROM evento_gruppo g WHERE g.evento = e.id
 ) THEN 1 ELSE 0 END
UNION ALL
SELECT e.id, 'gruppo esterno'
  FROM evento e
  JOIN evento_gruppo g ON g.evento = e.id
  JOIN gruppo l ON l.id = g.gruppo
 WHERE l.attivita IS DISTINCT FROM e.attivita
UNION ALL
SELECT m.id, 'messaggio vuoto'
  FROM messaggio m
 WHERE coalesce(btrim(m.testo), '') = ''
   AND NOT EXISTS (
       SELECT 1 FROM collegamento f WHERE f.messaggio = m.id
   );

COMMIT;
