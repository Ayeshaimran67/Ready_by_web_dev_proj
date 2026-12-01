const express = require('express');
const path = require('path');
const morgan = require('morgan');

const app = express();
app.use(express.json());
app.use(morgan('dev'));

app.use('/api/health', require('./routes/health'));
app.use('/api/auth', require('./routes/auth'));
app.use('/api/cafeterias', require('./routes/cafeterias'));
app.use('/api/orders', require('./routes/order'));
app.use('/api/wallet', require('./routes/wallet'));
app.use('/api/staff', require('./routes/staff'));
app.use('/api/admin', require('./routes/admin'));
app.use('/api', (req, res) => res.status(404).json({ message: 'Route not found' }));

// Serve your HTML pages from the same server (so no CORS needed)
const PUBLIC_DIR = path.join(__dirname, '..', '..', 'public');
app.use(express.static(PUBLIC_DIR));
app.get('/', (req, res) => res.sendFile(path.join(PUBLIC_DIR, 'login.html')));

app.use((err, req, res, next) => {
  if (!err.status) console.error(err);
  res.status(err.status || 500).json({
    message: err.status ? err.message : 'Something went wrong. Please try again.',
  });
});

module.exports = app;