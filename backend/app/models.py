from typing import Literal
from pydantic import BaseModel, Field


class RunRequest(BaseModel):
    message: str = Field(min_length=2, max_length=6000)
    mode: Literal['tutor', 'plan', 'career', 'quiz'] = 'tutor'
    minutes_per_day: int = Field(default=45, ge=10, le=240)
    days: int = Field(default=5, ge=1, le=14)


class PlanItem(BaseModel):
    title: str = Field(min_length=1, max_length=180)
    minutes: int = Field(default=25, ge=5, le=240)
    day: int = Field(default=1, ge=1, le=14)


class AgentOutput(BaseModel):
    title: str = Field(max_length=180)
    answer: str = Field(max_length=14000)
    takeaways: list[str] = Field(default_factory=list, max_length=6)
    proposed_tasks: list[PlanItem] = Field(default_factory=list, max_length=28)
    follow_up: str = ''


class NoteRequest(BaseModel):
    title: str = Field(min_length=1, max_length=180)
    content: str = Field(min_length=1, max_length=20000)
