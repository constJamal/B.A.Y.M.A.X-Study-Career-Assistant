import logging
import threading
import time
from collections import defaultdict, deque
from contextlib import asynccontextmanager
from fastapi import FastAPI, Header, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
import httpx
from .config import settings
from .store import Store
from .models import RunRequest, NoteRequest
from .agent import build_graph, run_agent

log=logging.getLogger('baymax')


def create_app(config=None, model=None):
    config=config or settings()
    db=Store(config.database_path)
    graph=build_graph(config,model)
    recent=defaultdict(deque); lock=threading.Lock()

    @asynccontextmanager
    async def lifespan(app):
        yield
        db.db.close()

    app=FastAPI(title='BAYMAX Agent API',version='2.0.0',lifespan=lifespan)
    app.add_middleware(CORSMiddleware,allow_origins=config.cors_origins,allow_methods=['GET','POST','DELETE'],allow_headers=['Authorization','Content-Type','X-Workspace-Token'])

    async def owner(request):
        token=request.headers.get('authorization','').removeprefix('Bearer ').strip()
        if config.require_auth:
            if not config.supabase_url or not config.supabase_anon_key:
                raise HTTPException(503,'Supabase authentication is not configured on this server.')
            if not token: raise HTTPException(401,'Sign in to use this workspace.')
            try:
                async with httpx.AsyncClient(timeout=10) as client:
                    r=await client.get(config.supabase_url.rstrip('/')+'/auth/v1/user',headers={'apikey':config.supabase_anon_key,'Authorization':'Bearer '+token})
                if r.status_code!=200: raise HTTPException(401,'Your session expired. Sign in again.')
                return r.json()['id']
            except httpx.HTTPError:
                raise HTTPException(503,'Could not verify sign-in. Try again shortly.')
        if not config.demo_mode and request.client and request.client.host not in ('127.0.0.1','::1','localhost','testclient'):
            raise HTTPException(403,'Public live-model access requires Supabase authentication. Configure REQUIRE_AUTH=true.')
        return None

    async def workspace(sid,request):
        user=await owner(request)
        if not db.allowed(sid,request.headers.get('x-workspace-token',''),user): raise HTTPException(401,'Workspace not found or access expired.')

    @app.get('/health')
    def health():
        return {'status':'ok','demo':config.demo_mode,'provider_ready':bool(config.openai_api_key.get_secret_value()),'auth_required':config.require_auth}

    @app.post('/sessions')
    async def sessions(request:Request):
        return db.create_session(await owner(request))

    @app.get('/sessions/{sid}')
    async def get_session(sid:str,request:Request):
        await workspace(sid,request)
        return {'notes':db.notes(sid),'runs':db.runs(sid)}

    @app.post('/sessions/{sid}/run')
    async def run(sid:str,payload:RunRequest,request:Request):
        await workspace(sid,request)
        now=time.monotonic()
        with lock:
            q=recent[sid]
            while q and now-q[0]>60:q.popleft()
            if len(q)>=8:raise HTTPException(429,'Please wait a minute before asking again.')
            q.append(now)
        if not config.demo_mode and not config.openai_api_key.get_secret_value():
            raise HTTPException(503,'Add OPENAI_API_KEY to backend/.env or enable preview mode.')
        try:
            # Keep synchronous model work off the event loop.
            from starlette.concurrency import run_in_threadpool
            result=await run_in_threadpool(run_agent,graph,payload.model_dump(),db.notes(sid),db.history(sid),config.demo_mode)
            db.save_run(sid,payload.message,result)
            log.info('agent_run mode=%s demo=%s stages=%d',payload.mode,config.demo_mode,len(result['trace']))
            return result
        except HTTPException: raise
        except Exception as exc:
            log.warning('agent_run_failed type=%s',type(exc).__name__)
            raise HTTPException(502,'The model could not complete this request. Your saved work is unchanged; please retry.')

    @app.post('/sessions/{sid}/notes')
    async def add_note(sid:str,payload:NoteRequest,request:Request):
        await workspace(sid,request)
        if len(db.notes(sid))>=50:raise HTTPException(422,'This workspace supports up to 50 notes. Remove an older note first.')
        return db.add_note(sid,payload.title,payload.content)

    @app.delete('/sessions/{sid}/notes/{nid}')
    async def delete_note(sid:str,nid:str,request:Request):
        await workspace(sid,request)
        if not db.delete_note(sid,nid):raise HTTPException(404,'Note not found.')
        return {'deleted':True}

    return app


app=create_app()
