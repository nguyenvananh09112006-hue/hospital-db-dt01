# Backup & Restore Benchmark — Issue #34

- **Database:** `hospital` (PostgreSQL trong container `hospital_postgres`)
- **Dataset:** 14.352 bản ghi trước dump (21 bảng `public`), 14.414 bản ghi sau restore (+62 dòng giữa hai mốc)
- **Backup (`pg_dump -Fc`):** `/tmp/hospital_issue34.dump`, dung lượng **291.2K**, thời gian **0.39s**
- **Restore (`pg_restore --no-owner --no-privileges`):** DB tạm `hospital_restore_test`, thời gian **0.61s**, sau đó `DROP DATABASE hospital_restore_test`
- **Lưu ý vận hành:** Tách riêng `DROP DATABASE IF EXISTS ...;` và `CREATE DATABASE ...;` để tránh lỗi `DROP DATABASE cannot run inside a transaction block`
