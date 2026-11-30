import React, { useState, useEffect } from 'react';
import MainPage from './pages/MainPage';
import ProfileManagerPage from './pages/ProfileManagerPage';

const App = () => {
  const [currentView, setCurrentView] = useState('main'); // 'main' or 'profile'
  const [currentUser, setCurrentUser] = useState(null);
  const [profiles, setProfiles] = useState([]);

  useEffect(() => {
    // Initialize the app
    initializeApp();
  }, []);

  const initializeApp = async () => {
    try {
      // Get or create a default user (single user approach)
      const usersResponse = await fetch('http://localhost:3001/api/get-users');
      const users = await usersResponse.json();
      
      if (users && users.length > 0) {
        setCurrentUser(users[0]);
      } else {
        // Create default user
        const userData = {
          name: 'Default user',
          email: 'default_email@mailinator.com',
          mobile: '900 00 000',
          address: 'Oslo, Norge'
        };
        
        const response = await fetch('http://localhost:3001/api/create-user', {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
          },
          body: JSON.stringify(userData)
        });
        
        const user = await response.json();
        setCurrentUser(user);
      }
    } catch (error) {
      console.error('Error initializing app:', error);
    }
  };

  const handleViewProfileManager = () => {
    setCurrentView('profile');
  };

  const handleBackToMain = () => {
    setCurrentView('main');
  };

  if (currentView === 'profile') {
    return (
      <div className="app">
        <ProfileManagerPage />
      </div>
    );
  }

  // Main view
  return (
    <div className="app">
      <MainPage />
    </div>
  );
};

export default App;