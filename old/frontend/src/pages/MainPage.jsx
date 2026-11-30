import React, { useState, useEffect } from 'react';
import Header from '../components/Header';
import Footer from '../components/Footer';

const MainPage = () => {
  const [currentView, setCurrentView] = useState('main');
  const [currentUser, setCurrentUser] = useState(null);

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
          name: 'Eivind Dyrlie',
          email: 'eivinddyrlie1@gmail.com',
          mobile: '908 63 135',
          address: 'Årnes, Norge'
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

  // If we're viewing profiles, render a placeholder (would be ProfileManagerPage in real implementation)
  if (currentView === 'profile') {
    return (
      <div className="app">
        <Header onBack={handleBackToMain} />
        <main>
          <div className="container">
            <h2>Profile Manager</h2>
            <p>Manage your CV profiles here.</p>
            <div className="profile-manager-placeholder">
              <p>Profile manager would be displayed here in a full implementation.</p>
            </div>
          </div>
        </main>
        <Footer />
      </div>
    );
  }

  // Main view - this is the main page content that was originally in index.html
  return (
    <div className="app">
      <Header />
      <main>
        <section id="features" className="features">
          <h2>Project Overview</h2>
          <div className="cards">
            <div className="card">
              <h3>Template</h3>
              <p>The reusable resume templates live in the <code>templates/</code> folder.</p>
              <p>Currently available templates:</p>
              <ul>
                <li>monogram-resume-template-black-new.html (Based on monogram-resume-template-black.pdf)</li>
                <li>TemplateFile.html (Original template)</li>
              </ul>
            </div>
            <div className="card">
              <h3>Main Page</h3>
              <p>This page is the primary entry point, styled by <code>main.css</code>.</p>
            </div>
            <div className="card">
              <h3>Styling</h3>
              <p>Separate CSS keeps the main layout and the template style independent.</p>
            </div>
          </div>
        </section>

        <section id="user-data" className="features">
          <h2>User Data Management</h2>
          <div className="cards">
            <div className="card">
              <h3>Create CV Profile</h3>
              <p>Create and manage CV profiles for different purposes.</p>
              <button onClick={handleViewProfileManager} className="btn btn-primary">
                Create CV
              </button>
            </div>
            <div className="card">
              <h3>View User Data</h3>
              <p>Browse existing user profiles and their data.</p>
              <button onClick={handleViewProfileManager} className="btn btn-primary">
                View Profiles
              </button>
            </div>
          </div>
        </section>

        <section id="pdf-export" className="features">
          <h2>PDF Export</h2>
          <div className="cards">
            <div className="card">
              <h3>Select Template</h3>
              <p>Choose from available templates for your CV.</p>
              <select id="templateSelect">
                <option value="">Select a template</option>
                <option value="monogram-resume-template-black.html">Monogram Resume Template - Black</option>
                <option value="TemplateFile.html">Original Template</option>
              </select>
            </div>
            <div className="card">
              <h3>Choose Data Fields</h3>
              <p>Select which data fields to include in the PDF.</p>
              <div id="fieldSelection"></div>
            </div>
            <div className="card">
              <h3>Generate PDF</h3>
              <p>Export your CV as a PDF document.</p>
              <button onClick={() => {
                const selectedTemplate = document.getElementById('templateSelect')?.value;
                if (!selectedTemplate) {
                  alert('Please select a template first');
                  return;
                }
                alert(`PDF generation would occur here with template: ${selectedTemplate}\n\nIn a full implementation, this would process the selected template with user data and generate a downloadable PDF.`);
              }} className="btn btn-primary">Generate PDF</button>
            </div>
          </div>
        </section>
      </main>
      <Footer />
    </div>
  );
};

export default MainPage;