
const { initializeApp, cert, getApps } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');

const serviceAccount = require('../serviceAccountKey.json');

// Inizializzazione Firebase Admin
const app = getApps().length === 0
    ? initializeApp({
        credential: cert(serviceAccount)
      })
    : getApps()[0];

// Esportiamo Firebase Authentication
const adminAuth = getAuth(app);

module.exports = adminAuth;
