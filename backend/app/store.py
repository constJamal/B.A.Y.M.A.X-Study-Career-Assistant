import hashlib
import json
import secrets
import sqlite3
import threading
from pathlib import Path
from uuid import uuid4


class Store:
    def __init__(self, path: str):
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        self.db = sqlite3.connect(path, check_same_thread=False)
        self.db.row_factory = sqlite3.Row
        self.lock = threading.RLock()
        self.db.executescript('''
          PRAGMA journal_mode=WAL;
          CREATE TABLE IF NOT EXISTS sessions(id TEXT PRIMARY KEY, token_hash TEXT, owner TEXT);
          CREATE TABLE IF NOT EXISTS messages(id INTEGER PRIMARY KEY, session TEXT, role TEXT, content TEXT);
          CREATE TABLE IF NOT EXISTS notes(id TEXT PRIMARY KEY, session TEXT, title TEXT, content TEXT);
          CREATE TABLE IF NOT EXISTS runs(id TEXT PRIMARY KEY, session TEXT, payload TEXT);
        ''')

    def create_session(self, owner=None):
        sid, token = str(uuid4()), secrets.token_urlsafe(32)
        with self.lock, self.db:
            self.db.execute('INSERT INTO sessions VALUES(?,?,?)', (sid, self.digest(token), owner))
        return {'session_id': sid, 'workspace_token': token}

    @staticmethod
    def digest(token):
        return hashlib.sha256(token.encode()).hexdigest()

    def allowed(self, sid, token, owner):
        with self.lock:
            row = self.db.execute('SELECT * FROM sessions WHERE id=?', (sid,)).fetchone()
        return bool(row and secrets.compare_digest(row['token_hash'], self.digest(token))
                    and (row['owner'] is None or row['owner'] == owner))

    def history(self, sid):
        with self.lock:
            rows = self.db.execute('SELECT role,content FROM messages WHERE session=? ORDER BY id DESC LIMIT 12', (sid,)).fetchall()
        return [dict(x) for x in reversed(rows)]

    def save_run(self, sid, message, result):
        with self.lock, self.db:
            self.db.executemany('INSERT INTO messages(session,role,content) VALUES(?,?,?)', [(sid,'user',message),(sid,'assistant',result['answer'])])
            self.db.execute('INSERT INTO runs VALUES(?,?,?)', (result['run_id'],sid,json.dumps(result)))

    def notes(self, sid):
        with self.lock:
            return [dict(x) for x in self.db.execute('SELECT id,title,content FROM notes WHERE session=? ORDER BY rowid DESC LIMIT 50', (sid,)).fetchall()]

    def add_note(self, sid, title, content):
        nid = str(uuid4())
        with self.lock, self.db:
            self.db.execute('INSERT INTO notes VALUES(?,?,?,?)', (nid,sid,title,content))
        return {'id':nid,'title':title,'content':content}

    def delete_note(self, sid, nid):
        with self.lock, self.db:
            return self.db.execute('DELETE FROM notes WHERE id=? AND session=?', (nid,sid)).rowcount > 0

    def runs(self, sid):
        with self.lock:
            rows=self.db.execute('SELECT payload FROM runs WHERE session=? ORDER BY rowid DESC LIMIT 30', (sid,)).fetchall()
        return [json.loads(x[0]) for x in rows]
