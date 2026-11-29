// const express = require('express');
// const mongoose = require('mongoose');

// const router = express.Router();

// // Quick check that the server and database are up
// router.get('/', (req, res) => {
//   res.json({
//     status: 'ok',
//     db: mongoose.connection.readyState === 1 ? 'connected' : 'not connected',
//   });
// });

// module.exports = router;

const express = require('express');
const { pool } = require('../config/db');

const router = express.Router();

// Quick check that the server and database are up
router.get('/', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ status: 'ok', db: 'connected' });
  } catch (err) {
    res.status(500).json({ status: 'error', db: 'not connected' });
  }
});

module.exports = router;