# CV Creator Application

This is an Electron application that integrates the frontend and backend functionality from the old CV Creator project.

## Features Implemented

1. **Frontend Integration**:
   - React-based UI with Header, Footer, and Main Page components
   - Profile Manager page for creating CV profiles
   - Responsive design using CSS from the original frontend

2. **Backend Integration**:
   - Express.js server that handles API requests
   - Database integration (SQLite) for user data persistence
   - RESTful API endpoints for users, profiles, and other entities

3. **Electron Integration**:
   - Proper Electron main process setup
   - Backend server startup within Electron app
   - Frontend rendering in Electron browser window

## Project Structure

```
src/
├── components/          # React components (Header, Footer)
├── pages/               # Page-level components (MainPage, ProfileManagerPage)
├── styles/              # CSS files
├── backend/             # Backend server code
│   ├── server.js        # Express server setup
│   └── utils/           # Database utilities
└── public/              # Static assets
```

## Getting Started

1. Install dependencies:
```bash
npm install
```

2. Start the application:
```bash
npm start
```

## API Endpoints

- `GET /api/health` - Check server status
- `POST /api/create-user` - Create a new user
- `GET /api/get-users` - Get all users

## Database

The application uses SQLite database stored in Electron's userData directory.

## Development

This application is built with:
- React (19.3.1)
- Express.js
- Electron (45.5.0)
- SQLite