import pytest
import time
from datetime import date, timedelta
from fastapi.testclient import TestClient
import uuid

from models import TaskStatus


class TestTaskCreationDelay:
    """Test that POST /tasks includes a 2 second delay."""

    def test_create_task_has_2s_delay(self, client):
        task_data = {
            "title": "Delayed Task",
            "description": "This task should take 2 seconds to create",
            "due_date": "2026-04-10",
            "status": "todo",
        }

        start_time = time.time()
        response = client.post("/tasks", json=task_data)
        elapsed_time = time.time() - start_time

        assert response.status_code == 200
        assert elapsed_time >= 2.0, f"Expected at least 2s delay, but took {elapsed_time:.2f}s"
        assert response.json()["title"] == "Delayed Task"


class TestBlockedTaskRelationship:
    """Test blocking relationship between tasks."""

    def test_create_blocked_task(self, client):
        # First, create a blocking task
        blocking_task_data = {
            "title": "Blocking Task",
            "description": "This task blocks another",
            "due_date": "2026-04-10",
            "status": "todo",
        }
        blocking_response = client.post("/tasks", json=blocking_task_data)
        blocking_task = blocking_response.json()
        blocking_id = blocking_task["id"]

        # Create a task blocked by the first task
        blocked_task_data = {
            "title": "Blocked Task",
            "description": "This task is blocked",
            "due_date": "2026-04-15",
            "status": "todo",
            "blocked_by_id": blocking_id,
        }
        blocked_response = client.post("/tasks", json=blocked_task_data)

        assert blocked_response.status_code == 200
        blocked_task = blocked_response.json()
        assert blocked_task["blocked_by_id"] == blocking_id
        assert blocked_task["blocked_by"] is not None
        assert blocked_task["blocked_by"]["id"] == blocking_id
        assert blocked_task["blocked_by"]["title"] == "Blocking Task"

    def test_cannot_block_self(self, client):
        # Create a task first
        task_data = {
            "title": "Self Block Test",
            "description": "Trying to block itself",
            "due_date": "2026-04-10",
            "status": "todo",
        }
        response = client.post("/tasks", json=task_data)
        task = response.json()
        task_id = task["id"]

        # Try to update it to block itself
        update_data = {
            "blocked_by_id": task_id,
        }
        update_response = client.put(f"/tasks/{task_id}", json=update_data)

        assert update_response.status_code == 422
        assert "cannot block itself" in update_response.json()["detail"].lower()

    def test_blocked_by_nonexistent_raises_404(self, client):
        fake_uuid = str(uuid.uuid4())
        task_data = {
            "title": "Task with fake blocker",
            "description": "Blocked by nonexistent task",
            "due_date": "2026-04-10",
            "status": "todo",
            "blocked_by_id": fake_uuid,
        }
        response = client.post("/tasks", json=task_data)

        assert response.status_code == 404
        assert "Blocking task not found" in response.json()["detail"]


class TestStatusFiltering:
    """Test filtering tasks by status."""

    def test_filter_tasks_by_status(self, client):
        # Create tasks with different statuses
        todo_task = client.post("/tasks", json={
            "title": "TODO Task",
            "description": "A todo task",
            "due_date": "2026-04-10",
            "status": "todo",
        }).json()

        in_progress_task = client.post("/tasks", json={
            "title": "In Progress Task",
            "description": "An in-progress task",
            "due_date": "2026-04-11",
            "status": "in_progress",
        }).json()

        done_task = client.post("/tasks", json={
            "title": "Done Task",
            "description": "A completed task",
            "due_date": "2026-04-12",
            "status": "done",
        }).json()

        # Filter by todo status
        todo_response = client.get("/tasks?status=todo")
        assert todo_response.status_code == 200
        todo_tasks = todo_response.json()
        assert len([t for t in todo_tasks if t["status"] == "todo"]) >= 1

        # Filter by in_progress status
        in_progress_response = client.get("/tasks?status=in_progress")
        assert in_progress_response.status_code == 200
        in_progress_tasks = in_progress_response.json()
        assert len([t for t in in_progress_tasks if t["status"] == "in_progress"]) >= 1

        # Filter by done status
        done_response = client.get("/tasks?status=done")
        assert done_response.status_code == 200
        done_tasks = done_response.json()
        assert len([t for t in done_tasks if t["status"] == "done"]) >= 1

    def test_filter_tasks_by_search(self, client):
        # Create tasks with different titles
        client.post("/tasks", json={
            "title": "Find me please",
            "description": "This should be found",
            "due_date": "2026-04-10",
            "status": "todo",
        })
        client.post("/tasks", json={
            "title": "Ignore this one",
            "description": "This should not be found",
            "due_date": "2026-04-11",
            "status": "todo",
        })

        # Search by title
        search_response = client.get("/tasks?search=find")
        assert search_response.status_code == 200
        found_tasks = search_response.json()
        assert len(found_tasks) >= 1
        assert "Find me please" in [t["title"] for t in found_tasks]

    def test_combined_filters(self, client):
        # Create tasks with different statuses
        client.post("/tasks", json={
            "title": "Searchable TODO",
            "description": "A searchable todo task",
            "due_date": "2026-04-10",
            "status": "todo",
        })
        client.post("/tasks", json={
            "title": "Searchable Done",
            "description": "A searchable done task",
            "due_date": "2026-04-11",
            "status": "done",
        })
        client.post("/tasks", json={
            "title": "Other TODO",
            "description": "Another todo task",
            "due_date": "2026-04-12",
            "status": "todo",
        })

        # Combined search and status filter
        combined_response = client.get("/tasks?search=searchable&status=todo")
        assert combined_response.status_code == 200
        combined_tasks = combined_response.json()
        assert len(combined_tasks) == 1
        assert combined_tasks[0]["title"] == "Searchable TODO"
        assert combined_tasks[0]["status"] == "todo"
