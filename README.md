# DT01 – Quản lý bệnh viện

Đồ án Cơ sở dữ liệu – Bộ môn HTTT, Khoa CNTT, Trường ĐH Công nghệ GTVT · **Nhóm 1**

Hệ thống quản lý bệnh viện với 5 tác nhân: Nhân viên hành chính, Bác sĩ, Dược sĩ, Kỹ thuật viên cận lâm sàng, Quản trị viên (đặc tả: [docs/specifications.md](docs/specifications.md)).  
**Yêu cầu riêng của đề tài DT01:** chặn kê đơn vượt tồn kho thuốc khả dụng (BR03) và truy vết lịch sử sửa đơn từ bảng kiểm toán `audit_log` kiểu `JSONB` (BR06).

---

## Công nghệ (theo `app/pom.xml` thực tế)

| Thành phần | Phiên bản thực tế | Ghi chú |
| --- | --- | --- |
| Java (JDK) | **25 LTS** (`eclipse-temurin:25`) | Bản LTS |
| Spring Boot | **4.1.3** | `spring-boot-starter-parent` |
| Spring Data JPA / Hibernate | Theo Spring Boot 4.1.3 | `ddl-auto: validate`, `open-in-view: false` |
| Flyway | Theo Spring Boot 4.1.3 | Kèm `flyway-database-postgresql`, đọc `database/migrations/` |
| OpenAPI / Swagger UI | **springdoc-openapi 3.3.0** | `springdoc-openapi-starter-webmvc-ui` |
| PostgreSQL | **18** (`postgres:18-alpine`) | Volume gắn tại `/var/lib/postgresql` |
| Testcontainers | Theo Spring Boot 4.1.3 | Kiểm thử tích hợp trên PostgreSQL 18 thật |
| Docker Compose | **v2** | Lệnh `docker compose` (3 service: `postgres-db`, `app`, `db-seed`) |
| Build | **Maven Wrapper** (`./mvnw`, `mvnw.cmd`) | Không cần cài sẵn Maven |

---

## Yêu cầu cài đặt (máy sạch)

- **Git**
- **Docker Desktop** (đã bật, có Docker Compose v2)
- *(Tùy chọn)* JDK 25 LTS chỉ cần khi muốn chạy ứng dụng hoặc `./mvnw test` trực tiếp ngoài Docker

---

## Chạy dự án trên máy sạch (≤ 5 lệnh)

```bash
git clone https://github.com/nguyenvananh09112006-hue/hospital-db-dt01.git
cd hospital-db-dt01
cp .env.example .env
docker compose up -d --build
docker compose ps
```

*(Trên Windows PowerShell, thay `cp .env.example .env` bằng `Copy-Item .env.example .env`.)*

Luồng khởi tạo tự động khi chạy `docker compose up -d --build`:
1. **`postgres-db`** khởi chạy PostgreSQL 18 và chạy `database/security/01_roles.sh` để tạo 5 role nhóm quyền + tài khoản ứng dụng quyền tối thiểu `hospital_app_user`.
2. **`app`** khởi chạy Spring Boot, tự động chạy toàn bộ **Flyway migrations** (`database/migrations/`) bằng tài khoản quản trị rồi mở ứng dụng kết nối bằng `hospital_app_user`.
3. **`db-seed`** tự động kiểm tra và nạp dữ liệu mẫu (`01_danh_muc.sql` và `02_giao_dich.sql`) một lần duy nhất (idempotent) ngay khi `app` ở trạng thái `healthy`.

### Đường dẫn truy cập sau khi dựng xong

| Dịch vụ | Địa chỉ mặc định (`SERVER_PORT=8080`) |
| --- | --- |
| **Giao diện web (6 nghiệp vụ)** | http://localhost:8080/ |
| **Swagger UI (OpenAPI 3)** | http://localhost:8080/swagger-ui.html |
| **OpenAPI JSON Spec** | http://localhost:8080/v3/api-docs |
| **Kiểm tra sức khỏe CSDL** | http://localhost:8080/api/health |

> Dừng hệ thống: `docker compose down` (thêm `-v` để xóa toàn bộ volume dữ liệu và dựng lại từ đầu).

---

## Tài khoản dùng thử (từ `database/seed/01_danh_muc.sql`)

Tất cả tài khoản mẫu dùng chung mật khẩu băm BCrypt: **`BenhVien@123`**

| Vai trò nghiệp vụ | Vai trò PostgreSQL (`SET LOCAL ROLE`) | Tên đăng nhập | Mật khẩu |
| --- | --- | --- | --- |
| Quản trị viên (`ADMIN`) | `role_admin` | `admin` | `BenhVien@123` |
| Bác sĩ (`BAC_SI`) | `role_doctor` | `bacsi.noi`, `bacsi.ngoai`, `bacsi.nhi`, `bacsi.noi2`, `bacsi.nhi2` | `BenhVien@123` |
| Dược sĩ (`DUOC_SI`) | `role_pharmacist` | `duocsi` | `BenhVien@123` |
| Nhân viên hành chính (`HANH_CHINH`) | `role_receptionist` | `tiepdon`, `thungan` | `BenhVien@123` |
| Kỹ thuật viên CLS (`KTV`) | `role_technician` | `ktv.xetnghiem`, `ktv.cdha`, `ktv.laymau` | `BenhVien@123` |

---

## 6 Nghiệp vụ chính qua REST API & Giao diện Web

| # | Nghiệp vụ | Endpoint | Vai trò | Đối tượng CSDL / Quy tắc |
| --- | --- | --- | --- | --- |
| 1 | Đặt lịch hẹn & xem lịch theo ngày | `POST /api/lich-hen`, `GET /api/lich-hen` | `HANH_CHINH`, `BAC_SI` | `uq_lich_hen_bac_si_khung_gio` (**BR01** → HTTP 409) |
| 2 | Bắt đầu khám, chỉ định CLS, kết thúc khám | `POST /api/ca-kham/{id}/bat-dau`, `.../chi-dinh`, `.../ket-thuc` | `BAC_SI` | Trigger **BR02**, **BR09**, **BR12** (HTTP 403/409) |
| 3 | Kê đơn & sửa đơn thuốc trước khi xuất | `POST /api/don-thuoc`, `PATCH /api/don-thuoc/{id}` | `BAC_SI` | Thủ tục `sp_ke_don`, **BR03** (vượt tồn → 409), **BR05** (409) |
| 4 | Xuất kho thuốc theo FEFO | `POST /api/don-thuoc/{id}/xuat-kho` | `DUOC_SI` | Thủ tục `sp_xuat_kho_fefo`, **BR04**, **BR11** |
| 5 | Lập hóa đơn BHYT & xác nhận thanh toán | `POST /api/hoa-don/lap`, `POST /api/hoa-don/{id}/thanh-toan` | `HANH_CHINH` | Thủ tục `sp_lap_hoa_don`, hàm `fn_tinh_vien_phi`, **BR07**, **BR14** |
| 6 | Tra cứu lịch sử sửa đơn thuốc (JSONB) | `GET /api/don-thuoc/{id}/lich-su` | `ADMIN` | Hàm `fn_lich_su_don`, `audit_log`, **BR06**, **BR13** |

---

## Dữ liệu mẫu

Dữ liệu mẫu tự động nạp qua service `db-seed` khi chạy `docker compose up -d --build`, hoặc nạp thủ công bằng 1 lệnh:

```bash
bash database/seed/load.sh
```

Quy mô: **≥ 100.000 ca khám**, **≥ 10.000 đơn thuốc**, dữ liệu tiếng Việt sinh tự động hoàn toàn (không dùng dữ liệu thật), chạy lại nhiều lần không lỗi trùng lặp. Chi tiết xem [database/seed/README.md](database/seed/README.md).

---

## Kiểm thử tự động (Testcontainers — 21 test)

```bash
cd app
./mvnw test        # Windows PowerShell: .\mvnw.cmd test
```

Toàn bộ bộ kiểm thử (**21 ca test**, vượt ngưỡng ≥ 15 ca) chạy trên **PostgreSQL 18 thật** do Testcontainers dựng tự động (yêu cầu Docker đang bật):
- Khởi động ứng dụng & Flyway migration (`HospitalManagementApplicationTests`, `HealthControllerTest`)
- Đăng nhập JWT, mật khẩu sai, tài khoản khóa, kê đơn vượt tồn BR03 (`AuthIntegrationTest`)
- Kê đơn qua `sp_ke_don`, rollback vượt tồn BR03, sửa đơn và tra cứu `fn_lich_su_don` BR06/BR13 (`DonThuocIntegrationTest`)
- Đặt lịch trùng BR01 (409), luồng lâm sàng đầy đủ 6 bước + FEFO + `sp_lap_hoa_don` đúng công thức BHYT + khóa thanh toán BR14, kiểm tra `/v3/api-docs` (`NghiepVuIntegrationTest`)
- Phân quyền RBAC 403 cho cả 4 vai trò, 401 thiếu JWT, lô hết hạn BR04/BR11 (409), bác sĩ truy cập chéo ca khám BR12 (403), sửa đơn đã xuất BR05 (409), sai định dạng BHYT BR08, ngày sinh tương lai BR15, giao diện web `/` và CORS (`SecurityAndBusinessRulesIntegrationTest`)

---

## Trình diễn yêu cầu riêng DT01

1. **Chặn kê đơn vượt tồn kho (BR03):**
   - Đăng nhập Bác sĩ (`bacsi.noi` / `BenhVien@123`) trên Giao diện web (mục **Quản lý đơn thuốc**) hoặc Swagger UI → gọi `POST /api/don-thuoc` với số lượng lớn hơn tồn khả dụng (hoặc bấm chip **Thử BR03 (99999)**).
   - PostgreSQL (`sp_ke_don` + trigger `fn_chan_ke_vuot_ton`) từ chối, rollback toàn bộ giao dịch và API trả về **HTTP 409 Conflict** kèm thông báo rõ số tồn khả dụng.
2. **Truy vết lịch sử sửa đơn thuốc từ `audit_log` JSONB (BR06):**
   - Bác sĩ gọi `PATCH /api/don-thuoc/{id}` để sửa số lượng thuốc hoặc lời dặn (trong giao dịch đã thiết lập `SET LOCAL app.current_user_id`).
   - Đăng nhập Quản trị viên (`admin` / `BenhVien@123`) → mở mục **Nhật ký thay đổi** hoặc gọi `GET /api/don-thuoc/{id}/lich-su` (`fn_lich_su_don`) → hiển thị rõ thời điểm, người sửa, tên trường, giá trị cũ và giá trị mới.

---

## Sao lưu và phục hồi

```bash
bash database/backup/backup.sh     # tạo file .dump trong database/backup/
bash database/backup/restore.sh <tên-file.dump>
```

---

## Cấu trúc thư mục

| Thư mục / tệp | Nội dung |
| --- | --- |
| `README.md`, `CONTRIBUTING.md` | Hướng dẫn chạy nhanh ≤ 5 lệnh, công nghệ, phân công thành viên |
| `docker-compose.yml`, `.env.example` | Dựng full-stack (`postgres-db` → `app` → `db-seed`), mẫu biến môi trường |
| `docs/` | Đặc tả, ERD, chuẩn hóa, từ điển dữ liệu, báo cáo (`docs/bao-cao/chuong-7.md`), slide |
| `database/migrations/` | DDL, view, thủ tục, hàm, trigger, phân quyền qua Flyway |
| `database/seed/` | Dữ liệu mẫu danh mục (`01_danh_muc.sql`) và giao dịch (`02_giao_dich.sql`), script `load.sh` |
| `database/security/` | Khởi tạo 5 vai trò nhóm quyền và `hospital_app_user` (`01_roles.sh`) |
| `database/queries.sql` | 20 truy vấn nghiệp vụ phủ 7 kỹ thuật SQL |
| `database/backup/` | Script sao lưu và phục hồi PostgreSQL |
| `app/` | Ứng dụng Spring Boot (21 entity JPA, 6 nghiệp vụ REST API, Swagger UI, Web UI, `Dockerfile`, 21 test) |

---

## Nguồn tham khảo

- Tài liệu PostgreSQL 18: https://www.postgresql.org/docs/
- Tài liệu Spring Boot 4: https://docs.spring.io/spring-boot/
- Tài liệu Flyway: https://documentation.red-gate.com/flyway
- Tài liệu Testcontainers: https://java.testcontainers.org/
- Tài liệu springdoc-openapi: https://springdoc.org/

Việc sử dụng công cụ AI được khai báo trong phụ lục báo cáo.
