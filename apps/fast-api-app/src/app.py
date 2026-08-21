from fastapi import FastAPI, Request, Response, status
from fastapi.staticfiles import StaticFiles
import logging
import time
import os
from fastapi.responses import JSONResponse

app = FastAPI()

@app.get("/health")
async def health():
    return {"status": "ok", "timestamp": time.time()}

app.mount(
    "/",
    StaticFiles(directory=os.path.join(os.path.dirname(__file__), "static"), html=True),
    name="static",
)
