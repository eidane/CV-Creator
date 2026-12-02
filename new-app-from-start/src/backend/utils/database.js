const sqlite3 = require('sqlite3').verbose();
const path = require('path');
const fs = require('fs-extra');
const { app } = require('electron');

class Database {
  constructor() {
    this.dbPath = path.join(app.getPath('userData'), 'cv-creator.db');
    this.db = null;
    this.init();
  }

  init() {
    // Ensure userData directory exists
    const userDataDir = app.getPath('userData');
    if (!fs.existsSync(userDataDir)) {
      fs.mkdirSync(userDataDir, { recursive: true });
    }

    // Initialize database
    this.db = new sqlite3.Database(this.dbPath, (err) => {
      console.log('Database path:', this.dbPath);
      if (err) {
        console.error('Error opening database:', err);
      } else {
        console.log('Connected to SQLite database');
        this.createTables();
      }
    });
  }

  createTables() {
    // Create users table
    const createUserTable = `
      CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT,
        mobile TEXT,
        address TEXT,
        created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
      )
    `;

    this.db.run(createUserTable, (err) => {
      if (err) {
        console.error('Error creating users table:', err);
      } else {
        console.log('Users table created or already exists');
      }
    });
  }

  createUser(userData, callback) {
    const sql = 'INSERT INTO users (name, email, mobile, address) VALUES (?, ?, ?, ?)';
    this.db.run(sql, [userData.name, userData.email, userData.mobile, userData.address], function(err) {
      if (err) {
        callback(err, null);
      } else {
        callback(null, { id: this.lastID, ...userData });
      }
    });
  }

  getAllUsers(callback) {
    const sql = 'SELECT * FROM users ORDER BY created_at DESC';
    this.db.all(sql, [], (err, rows) => {
      callback(err, rows);
    });
  }

  // Close database connection
  close() {
    if (this.db) {
      this.db.close();
    }
  }
}

module.exports = Database;