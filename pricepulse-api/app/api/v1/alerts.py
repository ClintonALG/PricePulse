"""
Định nghĩa REST endpoints phiên bản v1 cho cấu hình ngưỡng cảnh báo giảm giá.
Cho phép tạo, cập nhật, truy vấn trạng thái cảnh báo gắn với sản phẩm.

"""
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.dependencies import get_db
from app.repositories.alert_repo import AlertRepository
from app.schemas.alert import AlertResponse

router = APIRouter(prefix="/alerts", tags=["Alerts"])


@router.get("/", response_model=list[AlertResponse])
async def list_alerts(
    unread_only: bool = False,
    limit: int = 50,
    db: AsyncSession = Depends(get_db),
):
    repo = AlertRepository(db)
    return await repo.get_all(unread_only=unread_only, limit=limit)


@router.patch("/{alert_id}/read", response_model=AlertResponse)
async def mark_alert_as_read(
    alert_id: int,
    db: AsyncSession = Depends(get_db),
):
    repo = AlertRepository(db)
    alert = await repo.mark_as_read(alert_id)
    if not alert:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Không tìm thấy cảnh báo với ID {alert_id}.",
        )
    return alert