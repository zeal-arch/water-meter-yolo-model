from fastapi import APIRouter, FastAPI, BackgroundTasks

from conf.logging import CustomLoggers
from service.api.image_service import ImageService
from conf.config import Config
from models.models import ReadingExtractionRequest, ReadingExtractionResponse, FeedbackRequest, FeedbackResponse

from dotenv import load_dotenv

load_dotenv()
app = FastAPI()
router = APIRouter()
config = Config()
CustomLoggers(config=config)
reader_service = ImageService(config=config)
basepath = "/v1"

@app.get("/")
async def root():
    return {"message": "Hi, I am the meter reading assistant."}


@router.post("/extract-reading", response_model=ReadingExtractionResponse, response_model_exclude_none=True)
async def extract_reading(request: ReadingExtractionRequest, background_tasks: BackgroundTasks):
    response = reader_service.extract_reading(request, background_tasks)
    return response


@router.post("/feedback", response_model=FeedbackResponse, response_model_exclude_none=True)
async def log_feedback(request: FeedbackRequest, background_tasks: BackgroundTasks):
    response = reader_service.log_feedback(request, background_tasks)
    return response


app.include_router(router, prefix=basepath)
