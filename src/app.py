from fastapi import FastAPI, Request, Response, status
import logging
import time
import os
from fastapi.responses import JSONResponse


app = FastAPI()


@app.get("/health")
async def health():
    return {"status": "ok", "timestamp": time.time()}
