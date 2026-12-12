
const pool = require('../config/database');
const bcrypt = require('bcryptjs');

async function registrazione(req, res) {
    try {
        const { email, password, ruolo } = req.body;

        // Controllo dei dati
        if (!email || !password || ruolo === undefined) {
            return res.status(400).json({
                messaggio: 'Inserisci tutti i dati richiesti'
            });
        }

        // Controllo del ruolo
        if (![0, 1].includes(ruolo)) {
            return res.status(400).json({
                messaggio: 'Ruolo non valido'
            });
        }

        // Verifica se l'email è già registrata
        const risultato = await pool.query(
            'SELECT id FROM utenti WHERE email = $1',
            [email]
        );

        if (risultato.rows.length > 0) {
            return res.status(409).json({
                messaggio: 'Email già registrata'
            });
        }

        // Protezione della password
        const passwordHash = await bcrypt.hash(password, 10);

        // Inserimento dell'utente nel database
        const nuovoUtente = await pool.query(
            `INSERT INTO utenti (email, password, ruolo)
             VALUES ($1, $2, $3)
             RETURNING id, email, ruolo`,
            [email, passwordHash, ruolo]
        );

        return res.status(201).json({
            messaggio: 'Registrazione completata',
            utente: nuovoUtente.rows[0]
        });

    } catch (errore) {
        console.error('Errore registrazione:', errore);

        return res.status(500).json({
            messaggio: 'Errore durante la registrazione'
        });
    }
}

module.exports = {
    registrazione
};
