// Simple backend server for CV Creator application
const express = require('express');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3001;

// Middleware
app.use(express.json());
app.use(express.static(path.join(__dirname, '../public')));

// API endpoints (simplified version)
app.get('/api/health', (req, res) => {
  res.json({ status: 'OK', message: 'Backend server is running' });
});

// User endpoints
app.post('/api/create-user', (req, res) => {
  // Mock response for now - will be connected to database later
  const userData = req.body;
  res.status(201).json({ id: 1, ...userData });
});

app.get('/api/get-users', (req, res) => {
  // Mock response for now
  res.json([
    { id: 1, name: 'Eivind Dyrlie', email: 'eivinddyrlie1@gmail.com', mobile: '908 63 135', address: 'Årnes, Norge' }
  ]);
});

// Serve the main page
app.get('/', (req, res) => {
  res.send('CV Creator Backend Server');
});

// Start server and export for use in main process
const startServer = () => {
  return app.listen(PORT, () => {
    console.log(`Backend server listening on port ${PORT}`);
  });
};

module.exports = { app, startServer };