# AmiBot Buddy API (Render)

This is a small authenticated HTTP status/command-queue service.

## Render settings
- Runtime: Python 3
- Build command: `pip install -r requirements.txt`
- Start command: `gunicorn app:app`
- Root directory: leave blank
- Add environment variable `API_KEY` with a long random secret value.
- Choose the Free instance if you want to avoid the paid $7/month instance.

## Endpoints
- `GET /health` — public health check
- `GET /v1/status` — status (requires `X-API-Key`)
- `POST /v1/command` — enqueue JSON `{"command":"...","priority":"high"}`
- `POST /v1/commands/next` — consume next queued item
- `POST /v1/commands/clear` — clear queue

All `/v1/` endpoints require the `X-API-Key` request header.

Important: this service only stores and returns HTTP messages. It does not execute
Roblox/Delta scripts, control Blox Fruits, or provide an official AmiBot integration.
The queue is in-memory and is cleared when the service restarts or sleeps.
