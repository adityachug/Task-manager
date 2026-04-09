# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

### Backend (FastAPI)
```bash
cd backend

# Activate virtual environment
# Windows:
venv\Scripts\activate
# macOS/Linux:
source venv/bin/activate

# Run server
uvicorn main:app --reload --port 8000

# Run tests
python -m pytest tests/ -v

# Run single test file
python -m pytest tests/test_tasks.py -v

# Database migrations
alembic upgrade head
alembic revision --autogenerate -m "description"
```

### Flutter App
```bash
cd flutter_app

# Get dependencies
flutter pub get

# Run app
flutter run

# Run tests
flutter test

# Run single test file
flutter test path/to/test_file.dart

# Lint/analyze
flutter analyze

# Format code
dart format .
```

## Architecture

### Backend (`backend/`)
- **FastAPI** REST API with SQLAlchemy ORM and SQLite database
- **Entry point**: `main.py` - defines all CRUD endpoints for tasks
- **Models**: `models.py` - Task model with self-referencing relationship for task blocking
- **Schemas**: `schemas.py` - Pydantic models for request/response validation
- **Database**: `database.py` - SQLAlchemy session management
- **Migrations**: `alembic/` - Alembic handles schema migrations

**Key patterns**:
- UUID string primary keys via custom `UUIDString` type decorator
- Self-referencing `Task.blocked_by` relationship for dependency tracking
- 2-second artificial delay on POST/PUT to simulate network latency
- CORS enabled for `http://localhost:*` origins

### Flutter App (`flutter_app/`)
- **State management**: Riverpod with `StateNotifier` pattern
- **HTTP client**: Dio with base URL configuration (`http://localhost:8000`)
- **Entry point**: `lib/main.dart` - ProviderScope wrapper, Material app with custom dark theme

**Layer structure**:
```
lib/
├── main.dart           # App entry, theme config
├── core/
│   ├── api_client.dart # Dio wrapper with base URL
│   ├── constants.dart  # App-wide constants
│   └── theme.dart      # ThemeData configuration
├── models/
│   ├── task.dart       # Task domain model + serialization
│   └── task_status.dart # Status enum (todo, in_progress, done)
├── providers/
│   ├── task_provider.dart  # TaskNotifier with CRUD operations
│   └── draft_provider.dart # Draft task state for forms
├── screens/
│   ├── task_list_screen.dart   # Main list view with search/filter
│   └── task_form_screen.dart   # Create/edit task form
└── widgets/
    ├── blocked_banner.dart     # Shows when task is blocked
    ├── status_badge.dart       # Status indicator chip
    └── task_card.dart          # Individual task tile
```

**Key patterns**:
- `AsyncValue<List<Task>>` state in TaskNotifier for loading/error/data states
- Tasks can block other tasks via `blocked_by_id` field
- UI displays blocking status with `BlockedBanner` widget
- Draft task state managed separately in `DraftNotifier` for form inputs
