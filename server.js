const express = require('express');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

app.get('/', (req, res) => {
  res.sendFile(path.join(__dirname, 'public', 'login.html'));
});

// Example API endpoint ready to connect to config/db.js (MySQL)
app.get('/api/health', (req, res) => {
  res.json({ status: 'ok', app: 'ReadyBy Campus Dining' });
});

app.listen(PORT, () => {
  console.log(`ReadyBy server running at http://localhost:${PORT}`);
});
