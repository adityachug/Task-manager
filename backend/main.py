from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import select, func
from datetime import date, datetime
from typing import Optional
import asyncio
import uuid

from database import engine, SessionLocal, Base
from models import Task, TaskStatus
from schemas import TaskCreate, TaskUpdate, TaskResponse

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
        return tasks
    finally:
        db.close()


@app.post("/tasks", response_model=TaskResponse)
async def create_task(task: TaskCreate):
    db = SessionLocal()
    try:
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
        return db_task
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
        return task
    finally:
        db.close()


@app.put("/tasks/{task_id}", response_model=TaskResponse)
async def update_task(task_id: uuid.UUID, task_update: TaskUpdate):
    db = SessionLocal()
    try:
        await asyncio.sleep(2)  # Simulate delay

        result = db.execute(select(Task).where(Task.id == task_id))
        task = result.scalar_one_or_none()
        if not task:
            raise HTTPException(status_code=404, detail="Task not found")

        update_data = task_update.model_dump(exclude_unset=True)
        for field, value in update_data.items():
            setattr(task, field, value)

        task.updated_at = datetime.utcnow()
        db.commit()
        db.refresh(task)
        return task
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
