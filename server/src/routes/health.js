const express = require('express');
const mongoose = require('mongoose');

const router = express.Router();

// Quick check that the server and database are up
router.get('/', (req, res) => {
  res.json({
    status: 'ok',
    db: mongoose.connection.readyState === 1 ? 'connected' : 'not connected',
  });
});

module.exports = router;
