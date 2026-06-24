from __future__ import annotations

from fastapi import APIRouter

from app.api.v1 import admin, auth, categories, events, search

api_router = APIRouter()
api_router.include_router(events.router)
api_router.include_router(categories.router)
api_router.include_router(search.router)
api_router.include_router(auth.router)
api_router.include_router(admin.router)
