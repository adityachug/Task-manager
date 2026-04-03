# Flodo Tasks

A full-stack task management application built with Flutter (frontend) and FastAPI (backend).

## Project Structure

```
flodo-tasks/
├── backend/          # FastAPI + SQLAlchemy + SQLite
└── flutter_app/      # Flutter + Riverpod
```

## Backend Setup

### Prerequisites
- Python 3.11+
- pip

### Installation

```bash
cd backend

# Create virtual environment
python -m venv venv

# Activate virtual environment
# Windows:
venv\Scripts\activate
# macOS/Linux:
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt

# Run database migrations
alembic upgrade head

# Start the server
uvicorn main:app --reload --port 8000
```

The API will be available at `http://localhost:8000`.
API docs at `http://localhost:8000/docs`.

## Flutter Setup

### Prerequisites
- Flutter SDK 3.11+
- Dart 3.11+

### Installation

```bash
cd flutter_app

# Get dependencies
flutter pub get

# Run the app
flutter run
```

## Architecture

### Backend
- **FastAPI** - Web framework
- **SQLAlchemy** - ORM
- **Alembic** - Database migrations
- **SQLite** - Database

### Frontend
- **Riverpod** - State management
- **Dio** - HTTP client
- **Material Design** - UI components

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /tasks | List all tasks (supports ?search=&status=) |
| POST | /tasks | Create a new task |
| GET | /tasks/{id} | Get a single task |
| PUT | /tasks/{id} | Update a task |
| DELETE | /tasks/{id} | Delete a task |
