from pydantic import BaseModel, Field
from datetime import date, datetime
from typing import Optional
import uuid

from models import TaskStatus


class BlockedByInfo(BaseModel):
    id: uuid.UUID
    title: str


class TaskCreate(BaseModel):
    title: str = Field(..., min_length=1, max_length=255)
    description: str = Field(default="")
    due_date: date
    status: Optional[TaskStatus] = None
    blocked_by_id: Optional[uuid.UUID] = None


class TaskUpdate(BaseModel):
    title: Optional[str] = Field(None, min_length=1, max_length=255)
    description: Optional[str] = None
    due_date: Optional[date] = None
    status: Optional[TaskStatus] = None
    blocked_by_id: Optional[uuid.UUID] = None


class TaskResponse(BaseModel):
    id: uuid.UUID
    title: str
    description: str
    due_date: date
    status: TaskStatus
    blocked_by_id: Optional[uuid.UUID] = None
    blocked_by: Optional[BlockedByInfo] = None
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True
