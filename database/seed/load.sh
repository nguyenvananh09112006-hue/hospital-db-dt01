#!/bin/bash
set -euo pipefail

# ============================================================================
# DT01 – Nạp toàn bộ dữ liệu mẫu một lệnh (danh mục + giao dịch >= 10k/100k)
# Cách dùng: bash database/seed/load.sh
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

if [ -f "$ROOT_DIR/.env" ]; then
    set -a
    # shellcheck disable=SC1091
    source "$ROOT_DIR/.env"
    set +a
fi

POSTGRES_CONTAINER="${POSTGRES_CONTAINER:-hospital_postgres}"
POSTGRES_DB="${POSTGRES_DB:-hospital}"
POSTGRES_USER="${POSTGRES_USER:-postgres}"

SEED_DANH_MUC=""
if [ -f "$ROOT_DIR/database/seed/01_danh_muc.sql" ]; then
    SEED_DANH_MUC="$ROOT_DIR/database/seed/01_danh_muc.sql"
elif [ -f "$ROOT_DIR/database/01_danh_muc.sql" ]; then
    SEED_DANH_MUC="$ROOT_DIR/database/01_danh_muc.sql"
fi
SEED_GIAO_DICH="$ROOT_DIR/database/seed/02_giao_dich.sql"

START_TIME=$(date +%s)

echo "==> Kiểm tra container PostgreSQL ($POSTGRES_CONTAINER)..."
docker exec "$POSTGRES_CONTAINER" pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" >/dev/null

KHOA_COUNT=$(docker exec "$POSTGRES_CONTAINER" psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tAc "SELECT COUNT(*) FROM khoa_phong;")

if [ "$KHOA_COUNT" -eq 0 ]; then
    if [ -n "$SEED_DANH_MUC" ]; then
        echo "==> Nạp dữ liệu mẫu danh mục: $SEED_DANH_MUC"
        docker exec -i "$POSTGRES_CONTAINER" psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 < "$SEED_DANH_MUC"
    else
        echo "LỖI: Bảng khoa_phong đang trống và không tìm thấy 01_danh_muc.sql (ở database/seed/ hoặc database/)." >&2
        exit 1
    fi
else
    echo "==> Danh mục đã có dữ liệu ($KHOA_COUNT khoa_phong), bỏ qua bước nạp 01_danh_muc.sql."
fi

echo "==> Nạp dữ liệu mẫu giao dịch: $SEED_GIAO_DICH"
docker exec -i "$POSTGRES_CONTAINER" psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 < "$SEED_GIAO_DICH"

END_TIME=$(date +%s)
ELAPSED=$((END_TIME - START_TIME))

echo ""
echo "==> Thống kê số lượng bản ghi (21 bảng):"
docker exec "$POSTGRES_CONTAINER" psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -c "
SELECT ten_bang, so_ban_ghi
FROM (
    SELECT 'khoa_phong'          AS ten_bang, COUNT(*) AS so_ban_ghi FROM khoa_phong
    UNION ALL SELECT 'vai_tro',              COUNT(*) FROM vai_tro
    UNION ALL SELECT 'nhan_vien',            COUNT(*) FROM nhan_vien
    UNION ALL SELECT 'tai_khoan',            COUNT(*) FROM tai_khoan
    UNION ALL SELECT 'benh_nhan',            COUNT(*) FROM benh_nhan
    UNION ALL SELECT 'the_bhyt',             COUNT(*) FROM the_bhyt
    UNION ALL SELECT 'dich_vu_cls',          COUNT(*) FROM dich_vu_cls
    UNION ALL SELECT 'nha_cung_cap',         COUNT(*) FROM nha_cung_cap
    UNION ALL SELECT 'thuoc',                COUNT(*) FROM thuoc
    UNION ALL SELECT 'phieu_nhap_kho',       COUNT(*) FROM phieu_nhap_kho
    UNION ALL SELECT 'lo_thuoc',             COUNT(*) FROM lo_thuoc
    UNION ALL SELECT 'chi_tiet_phieu_nhap',  COUNT(*) FROM chi_tiet_phieu_nhap
    UNION ALL SELECT 'lich_truc',            COUNT(*) FROM lich_truc
    UNION ALL SELECT 'lich_hen',             COUNT(*) FROM lich_hen
    UNION ALL SELECT 'ca_kham',              COUNT(*) FROM ca_kham
    UNION ALL SELECT 'chi_tiet_chi_dinh',    COUNT(*) FROM chi_tiet_chi_dinh
    UNION ALL SELECT 'don_thuoc',            COUNT(*) FROM don_thuoc
    UNION ALL SELECT 'chi_tiet_don_thuoc',   COUNT(*) FROM chi_tiet_don_thuoc
    UNION ALL SELECT 'chi_tiet_xuat_lo',     COUNT(*) FROM chi_tiet_xuat_lo
    UNION ALL SELECT 'hoa_don',              COUNT(*) FROM hoa_don
    UNION ALL SELECT 'audit_log',            COUNT(*) FROM audit_log
) t
ORDER BY ten_bang;
"

echo "==> Hoàn tất nạp dữ liệu mẫu trong ${ELAPSED} giây."
