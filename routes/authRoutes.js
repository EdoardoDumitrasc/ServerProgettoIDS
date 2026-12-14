
const express = require('express');
const router = express.Router();

const authController = require('../controllers/authController');

// Endpoint registrazione
router.post('/registrazione', authController.registrazione);

// Recupera il profilo dell'utente autenticato tramite Firebase.
router.get('/profilo', authController.profilo);

module.exports = router;
