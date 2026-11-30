import React from 'react';

const Header = ({ onBack }) => {
  const handleCheckAPIStatus = () => {
    fetch('http://127.0.0.1:3001/api/health')
      .then(response => {
        if (response.ok) {
          return response.json();
        } else {
          throw new Error('API is not responding properly');
        }
      })
      .then(data => {
        alert(`API Status: ${data.status}\nMessage: ${data.message}`);
      })
      .catch(error => {
        console.error('Error checking API status:', error);
        alert('Failed to connect to API. Please check if the server is running.');
      });
  };

  return (
    <header className="main">
      <h1>Welcome to the Main Page</h1>
      <p className="subtitle">This is the main React page for the CV project.</p>
      <div className="actions">
        <button onClick={() => window.location.href = './templates/monogram-resume-template-black.html'} className="btn btn-primary">
          View new template file
        </button>
        <button onClick={() => window.location.href = './templates/template-cristi-laar.html'} className="btn btn-primary">
          View new template file 2
        </button>
        {onBack ? (
          <button onClick={onBack} className="btn btn-secondary">
            Back to Main Page
          </button>
        ) : (
          <button onClick={() => window.location.href = './index.html'} className="btn btn-secondary">
            Back to Main Page
          </button>
        )}
        <button onClick={() => window.location.href = '#pdf-export'} className="btn btn-secondary">
          Export to PDF
        </button>
        <button onClick={handleCheckAPIStatus} className="btn btn-secondary">
          Check API Status
        </button>
      </div>
    </header>
  );
};

export default Header;