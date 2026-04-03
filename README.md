# Flodo Tasks

A full-stack task management application built with Flutter (frontend) and FastAPI (backend).

## Project Structure

```
flodo-tasks/
├── backend/          # FastAPI + SQLAlchemy + SQLite + Alembic
└── flutter_app/      # Flutter + Riverpod + Dio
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

### Running Tests

```bash
cd backend
python -m pytest tests/ -v
```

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
- **SQLAlchemy** - ORM with UUID string primary keys
- **Alembic** - Database migrations
- **SQLite** - Database
- **Pydantic** - Request/response validation

### Frontend
- **Riverpod** - State management (StateNotifier)
- **Dio** - HTTP client with base URL configuration
- **Material Design** - UI components with custom theme

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /tasks | List all tasks (supports `?search=` and `?status=` filters) |
| POST | /tasks | Create a new task (2s delay, validates blocked_by_id) |
| GET | /tasks/{id} | Get a single task (includes nested `blocked_by` object) |
| PUT | /tasks/{id} | Update a task (2s delay, validates blocked_by_id) |
| DELETE | /tasks/{id} | Delete a task |
| GET | /tasks/{id}/can_unblock | Check if blocking task is done |

## Task Model

| Field | Type | Description |
|-------|------|-------------|
| id | UUID | Primary key (auto-generated) |
| title | String | Task title (required, max 255 chars) |
| description | String | Task description (optional) |
| due_date | Date | Due date (required) |
| status | Enum | `todo`, `in_progress`, `done` |
| blocked_by_id | UUID | Reference to blocking task (nullable) |
| created_at | DateTime | Auto-generated on creation |
| updated_at | DateTime | Auto-updated on modification |
