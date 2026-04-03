from fastapi import FastAPI, HTTPException, Query, status
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import select
from datetime import datetime
from typing import Optional
import asyncio
import uuid

from database import engine, SessionLocal, Base
from models import Task, TaskStatus
from schemas import TaskCreate, TaskUpdate, TaskResponse, BlockedByInfo

# Create tables
Base.metadata.create_all(bind=engine)

app = FastAPI(title="Flodo Tasks API")

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def _task_to_response(task: Task) -> TaskResponse:
    """Convert Task model to TaskResponse with nested blocked_by."""
    blocked_by = None
    if task.blocked_by:
        blocked_by = BlockedByInfo(id=task.blocked_by.id, title=task.blocked_by.title)
    return TaskResponse(
        id=task.id,
        title=task.title,
        description=task.description,
        due_date=task.due_date,
        status=task.status,
        blocked_by_id=task.blocked_by_id,
        blocked_by=blocked_by,
        created_at=task.created_at,
        updated_at=task.updated_at,
    )


@app.get("/tasks", response_model=list[TaskResponse])
async def list_tasks(
    search: Optional[str] = Query(None),
    status: Optional[TaskStatus] = Query(None)
):
    db = SessionLocal()
    try:
        query = select(Task)
        if search:
            query = query.where(
                (Task.title.ilike(f"%{search}%")) |
                (Task.description.ilike(f"%{search}%"))
            )
        if status:
            query = query.where(Task.status == status)
        query = query.order_by(Task.created_at.desc())
        result = db.execute(query)
        tasks = result.scalars().all()
        return [_task_to_response(t) for t in tasks]
    finally:
        db.close()


@app.post("/tasks", response_model=TaskResponse)
async def create_task(task: TaskCreate):
    db = SessionLocal()
    try:
        # Validate blocked_by_id if provided
        if task.blocked_by_id:
            # Cannot block itself (will be assigned a new ID, so this is only for future updates)
            blocking_task_result = db.execute(select(Task).where(Task.id == task.blocked_by_id))
            blocking_task = blocking_task_result.scalar_one_or_none()
            if not blocking_task:
                raise HTTPException(status_code=404, detail="Blocking task not found")

        await asyncio.sleep(2)  # Simulate delay

        db_task = Task(
            id=uuid.uuid4(),
            title=task.title,
            description=task.description,
            due_date=task.due_date,
            status=task.status or TaskStatus.todo,
            blocked_by_id=task.blocked_by_id,
        )
        db.add(db_task)
        db.commit()
        db.refresh(db_task)
        return _task_to_response(db_task)
    finally:
        db.close()


@app.get("/tasks/{task_id}", response_model=TaskResponse)
async def get_task(task_id: uuid.UUID):
    db = SessionLocal()
    try:
        result = db.execute(select(Task).where(Task.id == task_id))
        task = result.scalar_one_or_none()
        if not task:
            raise HTTPException(status_code=404, detail="Task not found")
        return _task_to_response(task)
    finally:
        db.close()


@app.put("/tasks/{task_id}", response_model=TaskResponse)
async def update_task(task_id: uuid.UUID, task_update: TaskUpdate):
    db = SessionLocal()
    try:
        result = db.execute(select(Task).where(Task.id == task_id))
        task = result.scalar_one_or_none()
        if not task:
            raise HTTPException(status_code=404, detail="Task not found")

        # Validate blocked_by_id if provided
        if task_update.blocked_by_id is not None:
            # Cannot block itself
            if task_update.blocked_by_id == task_id:
                raise HTTPException(
                    status_code=422,
                    detail="A task cannot block itself"
                )
            # Referenced task must exist
            blocking_result = db.execute(select(Task).where(Task.id == task_update.blocked_by_id))
            blocking_task = blocking_result.scalar_one_or_none()
            if not blocking_task:
                raise HTTPException(status_code=404, detail="Blocking task not found")

        await asyncio.sleep(2)  # Simulate delay

        update_data = task_update.model_dump(exclude_unset=True)
        for field, value in update_data.items():
            setattr(task, field, value)

        task.updated_at = datetime.utcnow()
        db.commit()
        db.refresh(task)
        return _task_to_response(task)
    finally:
        db.close()


@app.delete("/tasks/{task_id}")
async def delete_task(task_id: uuid.UUID):
    db = SessionLocal()
    try:
        result = db.execute(select(Task).where(Task.id == task_id))
        task = result.scalar_one_or_none()
        if not task:
            raise HTTPException(status_code=404, detail="Task not found")

        db.delete(task)
        db.commit()
        return {"message": "Task deleted"}
    finally:
        db.close()


@app.get("/tasks/{task_id}/can_unblock", response_model=dict)
async def can_unblock(task_id: uuid.UUID):
    """Check if a task can be unblocked (i.e., its blocking task is done)."""
    db = SessionLocal()
    try:
        result = db.execute(select(Task).where(Task.id == task_id))
        task = result.scalar_one_or_none()
        if not task:
            raise HTTPException(status_code=404, detail="Task not found")

        if not task.blocked_by_id:
            return {"can_unblock": True, "message": "Task is not blocked"}

        blocking_result = db.execute(select(Task).where(Task.id == task.blocked_by_id))
        blocking_task = blocking_result.scalar_one_or_none()

        if not blocking_task:
            return {"can_unblock": True, "message": "Blocking task not found, can unblock"}

        can_unblock = blocking_task.status == TaskStatus.done
        return {
            "can_unblock": can_unblock,
            "message": "Blocking task is done" if can_unblock else "Blocking task is not done"
        }
    finally:
        db.close()
