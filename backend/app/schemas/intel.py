from datetime import datetime
from typing import Optional
from uuid import UUID

from pydantic import BaseModel


class ArticlePublic(BaseModel):
    id: UUID
    title: str
    description: str
    original_language: str
    translated_title: Optional[str] = None
    translated_summary: Optional[str] = None
    source_name: str
    source_url: str
    article_url: str
    image_url: Optional[str] = None
    category: str
    severity: str
    published_at: Optional[datetime] = None
    fetched_at: datetime


class ArticleList(BaseModel):
    items: list[ArticlePublic]
    page: int
    page_size: int
    total: int


class VulnerabilityPublic(BaseModel):
    id: UUID
    cve_id: str
    description: str
    cvss_score: Optional[float] = None
    cvss_severity: str
    epss_score: Optional[float] = None
    epss_percentile: Optional[float] = None
    is_known_exploited: bool
    ransomware_use: str
    vendor: str
    product: str
    published_at: Optional[datetime] = None
    last_modified: Optional[datetime] = None


class VulnerabilityList(BaseModel):
    items: list[VulnerabilityPublic]
    page: int
    page_size: int
    total: int


class ProviderStatus(BaseModel):
    source: str
    status: str
    detail: str
    last_success_at: Optional[datetime] = None
    last_attempt_at: Optional[datetime] = None


class IntelligenceStats(BaseModel):
    articles: int
    cybersecurity: int
    technology: int
    vulnerabilities: int
    known_exploited: int
    sources: list[str]
    categories: list[str]
    providers: list[ProviderStatus]
