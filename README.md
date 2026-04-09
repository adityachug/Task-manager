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

# Update base URL if needed (lib/core/api_client.dart)
# Default: http://localhost:8000

# Run the app
flutter run
```

## Track Selection

- **Track**: A (Full-stack task management with Flutter + FastAPI)
- **Stretch Goal**: Debounced Autocomplete Search

## AI Usage Report

> *Developer to fill in:*
> - Which AI features were used (code completion, chat assistance, etc.)
> - Approximate percentage of code written with AI assistance
> - Any notable AI-generated implementations or refactors
> - Challenges encountered when working with AI

## Architecture Decisions

### Backend
- **FastAPI** chosen for its async support, automatic OpenAPI docs, and Pydantic validation
- **SQLAlchemy** as ORM with custom `UUIDString` type decorator for UUID primary keys
- **Alembic** for database migrations
- **SQLite** for simplicity and zero-configuration setup
- **`asyncio.sleep(2)`** added to POST/PUT endpoints to simulate network latency for realistic frontend loading states

### Frontend
- **Riverpod** for state management - chosen over Provider for better testability, compile-time safety, and no BuildContext dependency
- **Dio** for HTTP client - provides interceptors, better error handling, and cleaner API than raw http
- **SharedPreferences** for draft persistence - lightweight solution for storing incomplete task forms locally
- **Autocomplete with debouncing** - search suggestions appear immediately while API calls are debounced 300ms to reduce load

### Data Flow
- Tasks are fetched from API into `taskProvider`
- Filter logic lives in derived `filteredTasksProvider` that reacts to search/status changes
- Draft state stored in `draftProvider` with SharedPreferences persistence
- Form screens use controlled TextEditingControllers with real-time draft saving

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
