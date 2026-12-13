
const pool = require('../config/database');
const adminAuth = require('../config/firebaseAdmin');

async function registrazione(req, res) {

    const authHeader = req.headers.authorization;

    // 1. Controllo presenza token
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
        return res.status(401).json({
            messaggio: 'Token Firebase mancante'
        });
    }

    let client;

    try {

        // 2. Verifica token Firebase
        const idToken = authHeader.substring(7);

        const decodedToken = await adminAuth.verifyIdToken(idToken);

        const uid = decodedToken.uid;
        const email = decodedToken.email;

        // 3. Recupero informazioni da Android
        const {
            username,
            nome,
            cognome,
            ruolo,
            telefono
        } = req.body;

        // 4. Controllo dati obbligatori
        if (!username || !nome || !cognome || !ruolo || !email) {
            return res.status(400).json({
                messaggio: 'Dati obbligatori mancanti'
            });
        }

        // 5. Controllo ruolo
        if (!['studente', 'docente'].includes(ruolo)) {
            return res.status(400).json({
                messaggio: 'Ruolo non valido'
            });
        }

        client = await pool.connect();

        await client.query('BEGIN');

        // 6. Inserimento tabella utente
        await client.query(
            `INSERT INTO utente
            (uid, username, nome, cognome, ruolo)
            VALUES ($1, $2, $3, $4, $5)`,
            [uid, username, nome, cognome, ruolo]
        );

        // 7. Inserimento tabella contatto
        await client.query(
            `INSERT INTO contatto
            (uid, email, telefono)
            VALUES ($1, $2, $3)`,
            [uid, email, telefono || null]
        );

        await client.query('COMMIT');

        return res.status(201).json({
            messaggio: 'Registrazione completata',
            uid: uid
        });

    } catch (errore) {

        if (client) {
            await client.query('ROLLBACK');
        }

        console.error('Errore registrazione:', errore);

        if (errore.code === '23505') {
            return res.status(409).json({
                messaggio: 'Username o email già utilizzati'
            });
        }

        if (errore.code === '23503' ||
            errore.code === '23514' ||
            errore.code === '23502') {
            return res.status(400).json({
                messaggio: 'Dati non validi per il database'
            });
        }

        if (errore.code === 'auth/id-token-expired' ||
            errore.code === 'auth/argument-error' ||
            errore.code === 'auth/invalid-id-token') {
            return res.status(401).json({
                messaggio: 'Token Firebase non valido o scaduto'
            });
        }

        return res.status(500).json({
            messaggio: 'Errore durante la registrazione'
        });

    } finally {

        if (client) {
            client.release();
        }

    }
}

module.exports = {
    registrazione
};
