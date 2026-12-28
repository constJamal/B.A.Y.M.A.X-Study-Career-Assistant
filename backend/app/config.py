from functools import lru_cache
from pydantic import SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file='.env', extra='ignore')
    openai_api_key: SecretStr = SecretStr('')
    openai_model: str = 'gpt-4.1-mini'
    openai_base_url: str = 'https://api.openai.com/v1'
    demo_mode: bool = True
    database_path: str = './data/baymax.sqlite3'
    cors_origins: list[str] = ['http://localhost:8080', 'http://127.0.0.1:8080','http://127.0.0.1:8085']
    require_auth: bool = False
    supabase_url: str = ''
    supabase_anon_key: str = ''


@lru_cache
def settings():
    return Settings()
