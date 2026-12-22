# Backup & Restore Benchmark — Issue #34

- **Database:** `hospital` (PostgreSQL trong container `hospital_postgres`)
- **Dataset:** Đối chiếu `COUNT(*)` toàn bộ bảng schema `public` trước backup và sau restore — **khớp 100%** (`Compare-Object` không có chênh lệch, thay thế mốc `14.352` / `14.414` lệch `+62` dòng trước đó)
- **Backup (`pg_dump -Fc -d hospital -f`):** Xuất `database/backup/hospital_backup_20261222_215207.dump` (~298KB), sau đó dọn file tạm trong container và không giữ file dump nhị phân ngoài PR
- **Restore (`pg_restore --no-owner --no-privileges`):** DB tạm `hospital_restore_test`, thời gian **0.61s**, sau đó `DROP DATABASE hospital_restore_test`
- **Lưu ý vận hành:** Tách riêng `DROP DATABASE IF EXISTS ...;` và `CREATE DATABASE ...;` để tránh lỗi `DROP DATABASE cannot run inside a transaction block`
