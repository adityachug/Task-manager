from sqlalchemy import Column, String, Text, Date, DateTime, ForeignKey, Enum as SQLEnum, TypeDecorator
from sqlalchemy.dialects.sqlite import BLOB
from sqlalchemy.orm import relationship
from sqlalchemy.engine import Dialect
from datetime import datetime, date
import enum
import uuid
from typing import Optional

from database import Base


class TaskStatus(str, enum.Enum):
    todo = "todo"
    in_progress = "in_progress"
    done = "done"


class UUIDString(TypeDecorator):
    """Type decorator for storing UUID as string in SQLite."""
    impl = String
    cache_ok = True

    def process_bind_param(self, value: Optional[uuid.UUID], dialect: Dialect) -> Optional[str]:
        if value is not None:
            return str(value)
        return None

    def process_result_value(self, value: Optional[str], dialect: Dialect) -> Optional[uuid.UUID]:
        if value is not None:
            return uuid.UUID(value)
        return None


class Task(Base):
    __tablename__ = "tasks"

    id = Column(UUIDString(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    title = Column(String(255), nullable=False)
    description = Column(Text, nullable=True)
    due_date = Column(Date, nullable=False)
    status = Column(SQLEnum(TaskStatus), nullable=False, default=TaskStatus.todo)
    blocked_by_id = Column(UUIDString(36), ForeignKey("tasks.id"), nullable=True)
    created_at = Column(DateTime, nullable=False, default=datetime.utcnow)
    updated_at = Column(DateTime, nullable=False, default=datetime.utcnow, onupdate=datetime.utcnow)

    # Self-referencing relationship
    blocked_by = relationship("Task", remote_side=[id], foreign_keys=[blocked_by_id])
