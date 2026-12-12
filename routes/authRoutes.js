
const express = require('express');
const router = express.Router();

const authController = require('../controllers/authController');

// Endpoint registrazione
router.post('/registrazione', authController.registrazione);

module.exports = router;
