# Dữ liệu mẫu – DT01 Quản lý bệnh viện

## 1. Cấu trúc file seed
- `01_danh_muc.sql` *(TV2)*: 10 khoa/phòng phân cấp, 5 vai trò, 12 nhân viên, 12 tài khoản BCrypt (`BenhVien@123`), 2.000 bệnh nhân, 1.200 thẻ BHYT, 5 nhà cung cấp, 12 thuốc, 12 dịch vụ CLS và 12 lô thuốc thử nghiệm (gồm `T001`=5, `T002`=3 tồn ít và `T010`/`T011` hết hạn cho BR03/BR04).
- `02_giao_dich.sql` *(TV5)*: Sinh bằng SQL tập hợp (`generate_series`), nội dung tiếng Việt, chạy lại an toàn (idempotent), bảo toàn các thuốc tồn ít/hết hạn của TV2, phân bố bệnh nhân tái khám lệch (phục vụ Q08: từ 1 đến 60 lần khám/bệnh nhân), và tuân thủ đầy đủ trigger V2–V7 (`BR02`, `BR03`, `BR04`, `BR05`, `BR06`, `BR07`, `BR11`, `BR14`).
- `load.sh` *(TV5)*: Script nạp dữ liệu một lệnh, tự đo thời gian nạp và in `SELECT count(*)` cho cả 21 bảng.

## 2. Cách nạp một lệnh

Đảm bảo Docker PostgreSQL (`hospital_postgres`) đã chạy và Flyway đã áp dụng migration:

### Linux / macOS / Git Bash (Windows)
```bash
bash database/seed/load.sh
```

### Windows PowerShell (không cần Git Bash)
```powershell
Get-Content -Raw -Encoding UTF8 database\seed\01_danh_muc.sql | docker exec -i hospital_postgres psql -U postgres -d hospital -v ON_ERROR_STOP=1
Get-Content -Raw -Encoding UTF8 database\seed\02_giao_dich.sql | docker exec -i hospital_postgres psql -U postgres -d hospital -v ON_ERROR_STOP=1
```

## 3. Thời gian nạp & `SELECT count(*)` đo thực tế

Đo trên Docker `postgres:18-alpine` (đã bật đầy đủ `V1` + `V2` + `V3` BR03 + `V3_1` BR05 + `V4` Audit JSONB):
- `01_danh_muc.sql`: **0,14 giây**
- `02_giao_dich.sql`: **43,53 giây** *(bao gồm chạy trigger BR03, BR05 và ghi 8.640 bản ghi `audit_log`)*
- **Tổng thời gian nạp:** **43,67 giây** *(chạy lại lần 2 tự bỏ qua trong < 0,1 giây)*

| Bảng | Số bản ghi (`SELECT count(*)`) | Ghi chú |
| --- | ---: | --- |
| `audit_log` | 8.640 | Trigger BR06 ghi tự động khi chuyển trạng thái đơn |
| `benh_nhan` | 2.000 | Từ `01_danh_muc.sql` |
| `ca_kham` | **12.000** | Đạt ngưỡng **≥ 10.000** (có bệnh nhân tái khám cho Q08) |
| `chi_tiet_chi_dinh` | 14.250 | Chỉ định CLS |
| `chi_tiet_don_thuoc` | 18.240 | Chi tiết đơn thuốc (không vượt tồn BR03) |
| `chi_tiet_phieu_nhap` | 16 | Chi tiết nhập 16 lô bổ sung |
| `chi_tiet_xuat_lo` | 17.280 | Phân bổ lô FEFO cho đơn `DA_XUAT` |
| `dich_vu_cls` | 12 | Danh mục CLS |
| `don_thuoc` | 9.120 | Tối đa 1 đơn hiệu lực / ca khám (V2) |
| `hoa_don` | 10.800 | Đúng công thức BR07 & duy nhất BR14 |
| `khoa_phong` | 10 | Có khoa cha – con |
| `lich_hen` | **105.000** | Đạt ngưỡng **≥ 100.000** phục vụ đo hiệu năng / chỉ mục |
| `lich_truc` | 135 | Gồm 1 bác sĩ trực tuần không có lịch hẹn (Q17) |
| `lo_thuoc` | 28 | 12 lô TV2 (`T001`/`T002` tồn ít, `T010`/`T011` hết hạn) + 16 lô bổ sung |
| `nha_cung_cap` | 5 | Danh mục NCC |
| `nhan_vien` | 12 | Danh mục nhân viên |
| `phieu_nhap_kho` | 36 | Rải đều 12 tháng |
| `tai_khoan` | 12 | Mật khẩu băm BCrypt |
| `the_bhyt` | 1.200 | Thẻ BHYT còn hiệu lực |
| `thuoc` | 12 | Danh mục thuốc |
| `vai_tro` | 5 | 5 vai trò nghiệp vụ |
