"""Respuesta de POST /reports/upload-signature (API_CONTRACTS §4, ADR-0023)."""

from __future__ import annotations

from pydantic import BaseModel


class UploadSignatureOut(BaseModel):
    cloudName: str
    apiKey: str
    uploadUrl: str
    folder: str
    timestamp: int
    allowedFormats: str
    signature: str
