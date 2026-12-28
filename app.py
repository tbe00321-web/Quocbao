import os
import time
import secrets
from collections import deque
from threading import Lock
from flask import Flask, jsonify, request

app = Flask(__name__)
API_KEY = os.environ.get("API_KEY", "")
queue = deque(maxlen=1000)
lock = Lock()
started_at = time.time()

def authorized():
    supplied = request.headers.get("X-API-Key", "")
    return bool(API_KEY) and secrets.compare_digest(supplied, API_KEY)

@app.get("/")
def home():
    return jsonify(service="AmiBot Buddy API", status="online",
                   note="Queue/status service only; it does not control Roblox or Delta.")

@app.get("/health")
def health():
    return jsonify(ok=True)

@app.before_request
def protect_api():
    if request.path.startswith("/v1/") and not authorized():
        return jsonify(error="unauthorized"), 401

@app.get("/v1/status")
def status():
    with lock:
        queued = len(queue)
    return jsonify(online=True, queued_commands=queued,
                   uptime_seconds=int(time.time() - started_at),
                   integration="HTTP queue only")

@app.post("/v1/command")
def add_command():
    body = request.get_json(silent=True) or {}
    command = body.get("command")
    priority = body.get("priority", "normal")
    if not isinstance(command, str) or not command.strip():
        return jsonify(error="command must be a non-empty string"), 400
    if len(command) > 2000:
        return jsonify(error="command is too long"), 400
    item = {
        "id": secrets.token_urlsafe(12),
        "command": command.strip(),
        "priority": str(priority)[:32],
        "created_at": int(time.time())
    }
    with lock:
        if len(queue) == queue.maxlen:
            return jsonify(error="queue full"), 429
        queue.append(item)
    return jsonify(accepted=True, item=item), 202

@app.post("/v1/commands/next")
def next_command():
    # A trusted client with the same API key can poll and consume the next item.
    with lock:
        item = queue.popleft() if queue else None
    return jsonify(item=item)

@app.post("/v1/commands/clear")
def clear_commands():
    with lock:
        count = len(queue)
        queue.clear()
    return jsonify(cleared=count)

if __name__ == "__main__":
    port = int(os.environ.get("PORT", "10000"))
    app.run(host="0.0.0.0", port=port)
