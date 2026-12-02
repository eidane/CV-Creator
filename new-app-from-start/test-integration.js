// Simple test script to verify the integration works
const express = require('express');
const request = require('supertest');

// Test that our server can be started and responds properly
console.log('Testing CV Creator Application Integration...');

// Try to import our backend server
try {
  const { app, startServer } = require('./src/backend/server.js');
  console.log('✓ Backend server module imported successfully');
  
  // Test basic API endpoint
  const server = startServer();
  
  setTimeout(() => {
    // Test health endpoint
    request(app)
      .get('/api/health')
      .expect(200)
      .end((err, res) => {
        if (err) {
          console.error('✗ Health check failed:', err);
        } else {
          console.log('✓ Health check successful:', res.body);
        }
        
        // Close server
        server.close();
        console.log('✓ Test completed');
      });
  }, 1000);
  
} catch (error) {
  console.error('✗ Error importing backend:', error.message);
}