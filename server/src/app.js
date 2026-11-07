const express = require('express');
const cors = require('cors');
const morgan = require('morgan');

const app = express();

app.use(cors({ origin: process.env.CLIENT_URL || 'http://localhost:5173' }));
app.use(express.json());
app.use(morgan('dev'));

app.use('/api/health', require('./routes/health'));
// Teammates add their routes here, e.g.:
// app.use('/api/auth', require('./routes/auth'));
// app.use('/api/orders', require('./routes/orders'));
// app.use('/api/wallet', require('./routes/wallet'));

app.use((req, res) => res.status(404).json({ message: 'Route not found' }));

module.exports = app;
