import React, { useState } from 'react';
import Header from '../components/Header';
import Footer from '../components/Footer';

const ProfileManagerPage = () => {
  const [profileData, setProfileData] = useState({
    name: '',
    email: '',
    mobile: '',
    address: '',
    summary: '',
    motivation: '',
    interests: ''
  });
  
  const [isLoading, setIsLoading] = useState(false);
  const [saveStatus, setSaveStatus] = useState('');

  // Handle form input changes
  const handleInputChange = (e) => {
    const { name, value } = e.target;
    setProfileData(prev => ({
      ...prev,
      [name]: value
    }));
  };

  // Handle save profile functionality - THIS IS THE MISSING PIECE
  const handleSaveProfile = async () => {
    setIsLoading(true);
    setSaveStatus('');
    
    try {
      // Prepare data for saving
      const dataToSave = {
        user: {
          name: profileData.name,
          email: profileData.email,
          mobile: profileData.mobile,
          address: profileData.address
        },
        profile_data: profileData
      };
      
      // Call the existing service method that makes API calls
      const response = await fetch('http://localhost:3001/api/profiles', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify(dataToSave)
      });
      
      if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
      }
      
      const result = await response.json();
      setSaveStatus('success');
      
      // Reset form after successful save
      if (result && result.id) {
        setProfileData({
          name: '',
          email: '',
          mobile: '',
          address: '',
          summary: ''
        });
      }
    } catch (error) {
      console.error('Error saving profile:', error);
      setSaveStatus('error');
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <div className="app">
      <Header />
      <main>
        <section id="profile-editor" className="features" style={{ marginTop: '20px', padding: '20px', border: '1px solid #ccc', borderRadius: '5px' }}>
          <h2>Create New Profile</h2>
          
          <form>
            <div className="form-group">
              <label htmlFor="name">Full Name:</label>
              <input 
                type="text" 
                id="name"
                name="name"
                value={profileData.name}
                onChange={handleInputChange}
                placeholder="Enter your full name"
                required
              />
            </div>
            
            <div className="form-group">
              <label htmlFor="email">Email:</label>
              <input 
                type="email" 
                id="email"
                name="email"
                value={profileData.email}
                onChange={handleInputChange}
                placeholder="Enter your email"
                required
              />
            </div>
            
            <div className="form-group">
              <label htmlFor="mobile">Mobile:</label>
              <input 
                type="text" 
                id="mobile"
                name="mobile"
                value={profileData.mobile}
                onChange={handleInputChange}
                placeholder="Enter your mobile number"
              />
            </div>
            
            <div className="form-group">
              <label htmlFor="address">Address:</label>
              <textarea 
                id="address"
                name="address"
                value={profileData.address}
                onChange={handleInputChange}
                placeholder="Enter your address"
              />
            </div>
            
            <div className="form-group">
              <label htmlFor="motivation">Motivation:</label>
              <textarea 
                id="motivation"
                name="motivation"
                value={profileData.motivation}
                onChange={handleInputChange}
                placeholder="Enter your motivation text"
                rows="4"
              />
            </div>
            
            <div className="form-group">
              <label htmlFor="interests">Interests:</label>
              <textarea 
                id="interests"
                name="interests"
                value={profileData.interests}
                onChange={handleInputChange}
                placeholder="Enter your interests"
                rows="4"
              />
            </div>
          </form>
          
          <button 
            onClick={handleSaveProfile} 
            disabled={isLoading}
            className="btn btn-primary"
          >
            {isLoading ? 'Saving...' : 'Save Profile'}
          </button>
          
          {saveStatus === 'success' && (
            <div className="alert alert-success" style={{ marginTop: '10px' }}>
              Profile saved successfully!
            </div>
          )}
          
          {saveStatus === 'error' && (
            <div className="alert alert-danger" style={{ marginTop: '10px' }}>
              Error saving profile. Please try again.
            </div>
          )}
        </section>
      </main>
      <Footer />
    </div>
  );
};

export default ProfileManagerPage;