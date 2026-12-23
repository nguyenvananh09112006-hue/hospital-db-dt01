# Chương 7 – Tích hợp ứng dụng (DT01: Quản lý bệnh viện)

> **Phụ trách:** TV5 – Đinh Tuấn Cường (`@cuongdanghocutt-afk`)  
> **Đối chiếu yêu cầu:** Hạng mục 15 (Ứng dụng tích hợp ≥ 6 nghiệp vụ ORM + OpenAPI + Giao diện), Hạng mục 16 (Kiểm thử tự động Testcontainers ≥ 15 ca), Hạng mục 17 (Triển khai `docker compose` trên máy sạch) & Slide 16–17.

---

## 7.1. Kiến trúc tổng thể và Ngăn xếp công nghệ

Ứng dụng quản lý bệnh viện DT01 được xây dựng theo **kiến trúc phân tầng (Layered Architecture)** tách biệt rõ giữa tầng trình bày (Web UI / Swagger UI), tầng điều phối REST API, tầng nghiệp vụ giao dịch (`@Transactional`), tầng ánh xạ ORM (Spring Data JPA / Hibernate) và tầng dữ liệu PostgreSQL 18.

```mermaid
flowchart LR
    UI["Giao diện Web (HTML/CSS/JS)\n& Swagger UI (/swagger-ui.html)"] --> SEC["Spring Security\nJwtAuthenticationFilter + CORS"]
    SEC --> CTRL["Controller Layer\n(6 nghiệp vụ REST API)"]
    CTRL --> SVC["Service Layer\n(@Transactional)"]
    SVC --> TX["HospitalJpaTransactionManager\n+ DatabaseContextService\n(SET LOCAL app.current_user_id\n& SET LOCAL ROLE)"]
    TX --> ORM["Spring Data JPA / Hibernate\n(21 Entities, ddl-auto=validate)"]
    TX --> SP["JDBC CallableStatement\nsp_ke_don · sp_xuat_kho_fefo\nsp_lap_hoa_don · fn_lich_su_don"]
    ORM --> PG[("PostgreSQL 18\n(APP_DB_USER = hospital_app_user)")]
    SP --> PG
    FW["Flyway Migration\n(POSTGRES_USER)"] -.->|"V1..V8 + R__phan_quyen"| PG
```

### Phiên bản công nghệ thực tế (`app/pom.xml`)

| Thành phần | Phiên bản | Vai trò |
| --- | --- | --- |
| Java (JDK) | **25 LTS** (`eclipse-temurin:25`) | Runtime & biên dịch (`--release 25`) |
| Spring Boot | **4.1.3** | Framework lõi, WebMVC, Security, Data JPA |
| Hibernate ORM | Theo Spring Boot 4.1.3 | Ánh xạ 21 bảng, kiểm tra lược đồ `validate` |
| Flyway | Theo Spring Boot 4.1.3 | Quản trị phiên bản CSDL từ `database/migrations/` |
| springdoc-openapi | **3.3.0** | Sinh tài liệu OpenAPI 3 & Swagger UI có Bearer JWT |
| PostgreSQL | **18** (`postgres:18-alpine`) | Hệ quản trị CSDL quan hệ chính |
| Testcontainers | Theo Spring Boot 4.1.3 | Dựng PostgreSQL 18 thật cho 21 ca kiểm thử tự động |
| Docker & Compose v2 | Multi-stage Dockerfile | Triển khai full-stack trên máy sạch |

---

## 7.2. Ánh xạ ORM (JPA/Hibernate) và Nguyên tắc an toàn CSDL

### Các nguyên tắc bắt buộc được tuân thủ trong cấu hình (`application.yml`)

1. **Nghiêm cấm `ddl-auto=update/create`:** Cấu hình `spring.jpa.hibernate.ddl-auto: validate` buộc Hibernate đối chiếu chính xác 21 lớp `@Entity` với lược đồ vật lý do Flyway tạo ra; mọi sai lệch tên bảng/cột sẽ báo lỗi ngay lúc khởi động.
2. **Tắt Open Session in View (`spring.jpa.open-in-view: false`):** Toàn bộ truy vấn dữ liệu phải hoàn tất gọn trong phạm vi `@Transactional` ở Service, kết hợp `JOIN FETCH` trên các truy vấn danh sách (`LichHenRepository.findByNgayKhamWithDetails`, `ChiTietXuatLoRepository.findByDonThuocIdWithDetails`, `TaiKhoanRepository.findByTenDangNhapWithDetails`) nhằm ngăn ngừa `LazyInitializationException` và bài toán N+1.
3. **100% truy vấn tham số hóa:** Không nối chuỗi SQL; các lời gọi thủ tục/hàm dùng `CallableStatement` (`CALL sp_ke_don(?, ?, CAST(? AS jsonb), ?, ?)`, `CALL sp_xuat_kho_fefo(?, ?)`, `CALL sp_lap_hoa_don(?, ?)`) hoặc `JdbcTemplate` tham số hóa.
4. **Đồng bộ Persistence Context sau Stored Procedure:** Sau khi gọi thủ tục trong PostgreSQL, Service gọi `entityManager.clear()` để loại bỏ bộ đệm cấp 1 của Hibernate trước khi đọc lại trạng thái đơn thuốc/hóa đơn vừa được CSDL cập nhật.
5. **Tôn trọng quyền tối thiểu (BR13) ngay trong tầng JPA:**
   - `LichHenService.datLich` dùng `nhanVienRepository.getReferenceById(bacSiId)` để gán khóa ngoại mà không phát sinh lệnh `SELECT` trên bảng `nhan_vien` (do `role_receptionist` không có quyền đọc trực tiếp `nhan_vien`).
   - `DonThuocService.layLichSuSuaDon` gọi thẳng `SELECT * FROM fn_lich_su_don(?)` (không gọi `donThuocRepository.existsById`) để `role_admin` không bị từ chối quyền trên `don_thuoc`.
   - `HoaDonService.thanhToan` cập nhật đúng 3 cột `trang_thai`, `thu_ngan_id`, `ngay_thanh_toan` bằng `JdbcTemplate` tham số hóa để không chạm các cột bất biến (`ngay_lap`, `tong_tien`) theo trigger **BR14**.

### Danh mục 21 Entity ánh xạ 1–1 với lược đồ vật lý (`V1__init_schema.sql`)

| Nhóm bảng | Các lớp Entity (`com.hospital.entity`) | Bảng PostgreSQL tương ứng |
| --- | --- | --- |
| Tổ chức & Nhân sự (4) | `KhoaPhong`, `VaiTro`, `NhanVien`, `TaiKhoan` | `khoa_phong`, `vai_tro`, `nhan_vien`, `tai_khoan` |
| Bệnh nhân & BHYT (2) | `BenhNhan`, `TheBhyt` | `benh_nhan`, `the_bhyt` |
| Danh mục & Kho dược (5) | `DichVuCls`, `NhaCungCap`, `Thuoc`, `PhieuNhapKho`, `LoThuoc`, `ChiTietPhieuNhap` *(6)* | `dich_vu_cls`, `nha_cung_cap`, `thuoc`, `phieu_nhap_kho`, `lo_thuoc`, `chi_tiet_phieu_nhap` |
| Khám chữa bệnh (4) | `LichTruc`, `LichHen`, `CaKham`, `ChiTietChiDinh` | `lich_truc`, `lich_hen`, `ca_kham`, `chi_tiet_chi_dinh` |
| Kê đơn, Xuất kho & Hóa đơn (4) | `DonThuoc`, `ChiTietDonThuoc`, `ChiTietXuatLo`, `HoaDon` | `don_thuoc`, `chi_tiet_don_thuoc`, `chi_tiet_xuat_lo`, `hoa_don` |
| Kiểm toán (1) | `AuditLog` | `audit_log` |

---

## 7.3. Xác thực JWT và Phân quyền kép (Spring Security + PostgreSQL RBAC)

Hệ thống tách biệt hai kết nối CSDL:
- **Flyway Migration** sử dụng `POSTGRES_USER` để tạo/cập nhật lược đồ và đối tượng CSDL.
- **Ứng dụng Spring Boot** kết nối bằng tài khoản không có quyền quản trị **`APP_DB_USER = hospital_app_user`** (`NOSUPERUSER NOINHERIT`).

Khi người dùng đăng nhập qua `POST /api/auth/login`, mật khẩu được đối chiếu bằng `BCryptPasswordEncoder` và cấp phát JWT ký `HMAC-SHA256` chứa `taiKhoanId`, `nhanVienId`, `maVaiTro`, `dbRoleName`. Trên mỗi giao dịch `@Transactional`, `HospitalJpaTransactionManager` ủy quyền cho `DatabaseContextService` thực thi hai lệnh ở đầu giao dịch:

1. `SELECT set_config('app.current_user_id', ?, true)` — truyền ID người dùng hiện tại vào biến phiên cục bộ để trigger kiểm toán **BR06** và trigger chủ sở hữu ca khám **BR12** đọc được.
2. `SET LOCAL ROLE <db_role_name>` (sau khi kiểm tra nghiêm ngặt trong danh sách trắng `ALLOWED_DB_ROLES`) — hạ quyền kết nối về đúng vai trò PostgreSQL (`role_admin`, `role_receptionist`, `role_doctor`, `role_pharmacist`, `role_technician`) cho đến hết giao dịch.

Nhờ cơ chế phân quyền kép này:
- Tầng HTTP (`SecurityConfig`) chặn sớm bằng **HTTP 401** (thiếu/sai JWT) và **HTTP 403** (sai vai trò), đồng thời cấu hình **CORS** cho nguồn `localhost`/`127.0.0.1` và chặn mặc định `.anyRequest().denyAll()`.
- Tầng CSDL (PostgreSQL `GRANT`/`REVOKE` + trigger) vẫn bảo vệ độc lập ngay cả khi có lỗi ở tầng ứng dụng.

---

## 7.4. Tích hợp 6 nghiệp vụ cốt lõi, OpenAPI/Swagger và Giao diện Web

### Bảng ánh xạ 6 nghiệp vụ cốt lõi

| # | Nghiệp vụ | API Endpoint | Vai trò | Cơ chế CSDL & Ánh xạ lỗi (`GlobalExceptionHandler`) |
| --- | --- | --- | --- | --- |
| 1 | Đặt lịch hẹn & tra cứu theo ngày | `POST /api/lich-hen`<br>`GET /api/lich-hen?ngay=` | `HANH_CHINH`, `BAC_SI` | ORM JPA `saveAndFlush`; trùng `(bac_si_id, ngay_kham, ca_kham, so_thu_tu)` → **BR01** (HTTP `409`) |
| 2 | Khám bệnh & chỉ định CLS | `POST /api/ca-kham/{id}/bat-dau`<br>`POST /api/ca-kham/{id}/chi-dinh`<br>`POST /api/ca-kham/{id}/ket-thuc` | `BAC_SI` | ORM JPA `@Transactional`; trigger **BR02** (`409`), **BR09** (`409`), **BR12** bác sĩ khác (`403`) |
| 3 | Kê đơn & sửa đơn thuốc | `POST /api/don-thuoc`<br>`PATCH /api/don-thuoc/{id}` | `BAC_SI` | Gọi `CALL sp_ke_don(...)`; vượt tồn → **BR03** (`409` + rollback); đơn đã xuất → **BR05** (`409`) |
| 4 | Xuất kho thuốc theo FEFO | `POST /api/don-thuoc/{id}/xuat-kho` | `DUOC_SI` | Gọi `CALL sp_xuat_kho_fefo(?, ?)`; lô hết hạn/thiếu tồn → **BR04 / BR11** (`409`) |
| 5 | Lập hóa đơn BHYT & thanh toán | `POST /api/hoa-don/lap`<br>`POST /api/hoa-don/{id}/thanh-toan` | `HANH_CHINH` | Gọi `CALL sp_lap_hoa_don(?, ?)` (`fn_tinh_vien_phi`); sửa/thanh toán lại → **BR14** (`409`) |
| 6 | Tra cứu lịch sử sửa đơn thuốc | `GET /api/don-thuoc/{id}/lich-su` | `ADMIN` | Gọi `SELECT * FROM fn_lich_su_don(?)` đọc `audit_log` JSONB (**BR06**, **BR13**) |

### OpenAPI / Swagger UI và Giao diện Web

- **Swagger UI (`/swagger-ui.html`):** Cấu hình trong `OpenApiConfig.java` với nút **Authorize (Bearer JWT)**, phân nhóm tiếng Việt theo 6 nghiệp vụ và ví dụ dữ liệu mẫu (`@Schema(example = ...)`).
- **Giao diện Web (`app/src/main/resources/static/`):** Phục vụ trực tiếp tại `http://localhost:8080/` (không cần cài Node.js khi chạy Docker), hỗ trợ Dark/Light mode, chỉnh cỡ chữ `A / A+ / A++`, biểu đồ doanh thu/BHYT/tồn kho FEFO, đầy đủ 6 phân hệ thao tác API thật + hộp thoại đăng nhập JWT + **Live API Trace Inspector** hiển thị trực tiếp mã HTTP `200/201/403/409` và JSON phản hồi từ Spring Boot. Khung giao diện được tách rõ theo phân hệ để TV1 có thể mở rộng thêm trang đặt lịch & tra lịch sử nếu cần.

---

## 7.5. Triển khai yêu cầu riêng DT01 trên ứng dụng (Slide 17)

### 1. Chặn kê đơn vượt tồn kho khả dụng (BR03)

```mermaid
sequenceDiagram
    actor BS as Bác sĩ (Web UI / Swagger)
    participant API as DonThuocController / Service
    participant PG as PostgreSQL (sp_ke_don + fn_chan_ke_vuot_ton)
    BS->>API: POST /api/don-thuoc (soLuong = 10, tồn khả dụng = 5)
    API->>PG: SET LOCAL app.current_user_id & SET LOCAL ROLE role_doctor
    API->>PG: CALL sp_ke_don(caKhamId, bacSiId, jsonb, loiDan, OUT id)
    PG-->>API: RAISE EXCEPTION 'BR03: Thuốc ... chỉ còn 5 đơn vị khả dụng...'
    PG->>PG: ROLLBACK toàn bộ giao dịch (không lưu don_thuoc / chi_tiet)
    API-->>BS: HTTP 409 Conflict {"success": false, "message": "BR03: ..."}
```

- Mọi bước kiểm tra tồn kho khả dụng (chỉ tính các lô chưa hết hạn `han_su_dung > CURRENT_DATE`) và khóa dòng tránh race condition diễn ra **nguyên tử trong PostgreSQL**.
- `GlobalExceptionHandler` phân tách `SQLException` gốc, nhận diện tiền tố `BR03:` và trả về **HTTP 409 Conflict** kèm thông báo tiếng Việt chi tiết hiển thị ngay trên giao diện người dùng.

### 2. Truy vết lịch sử sửa đơn thuốc từ `audit_log` JSONB (BR06)

1. Khi bác sĩ cập nhật đơn thuốc qua `PATCH /api/don-thuoc/{id}` (ví dụ đổi `so_luong` từ `2` thành `4` hoặc đổi `loi_dan`), `DatabaseContextService` đã gán `app.current_user_id = tai_khoan_id` ở đầu giao dịch.
2. Trigger `trg_audit_don_thuoc` và `trg_audit_chi_tiet_don_thuoc` tự động tính diff giữa `OLD` và `NEW` và chèn vào `audit_log.data_changes` dưới dạng `JSONB` (`{"old": ..., "new": ..., "changed": {"so_luong": {"old": 2, "new": 4}}}`).
3. Khi Quản trị viên gọi `GET /api/don-thuoc/{id}/lich-su`, ứng dụng thực thi `SELECT * FROM fn_lich_su_don(?)` dưới vai trò `role_admin` và trả về bảng lịch sử gồm thời điểm, họ tên + tên đăng nhập người sửa, trường thay đổi, giá trị cũ và giá trị mới. Người dùng không phải `ADMIN` (Bác sĩ, Dược sĩ, Hành chính) bị chặn với **HTTP 403 Forbidden** (BR13).

---

## 7.6. Kiểm thử tự động trên PostgreSQL thật (Testcontainers — 21 test)

Toàn bộ kiểm thử nằm trong `app/src/test/java/com/hospital/`, sử dụng `AbstractIntegrationTest` khởi tạo một container `postgres:18-alpine` thật và chạy Flyway trước khi thực thi từng lớp test. Kết quả chạy `./mvnw clean test`: **21/21 test đạt (`BUILD SUCCESS`, 0 Failures, 0 Errors, 0 Skipped)** — vượt yêu cầu tối thiểu 15 test.

| Lớp kiểm thử | Số test | Nội dung & Quy tắc nghiệp vụ được kiểm chứng |
| --- | :---: | --- |
| `HealthControllerTest` | 1 | Unit/MockMvc kiểm tra endpoint `/api/health` |
| `HospitalManagementApplicationTests` | 1 | Khởi động Spring Context, kết nối Testcontainers PostgreSQL 18 và chạy Flyway |
| `AuthIntegrationTest` | 4 | Đăng nhập đúng trả JWT + `dbRoleName`; sai mật khẩu (401); tài khoản bị khóa (401); kê đơn vượt tồn trả 409 |
| `DonThuocIntegrationTest` | 2 | Kê đơn vượt tồn qua `sp_ke_don` trả HTTP 409 + xác nhận rollback toàn phần (**BR03**); kê đơn hợp lệ → sửa `so_luong`/`loi_dan` → `role_admin` tra `fn_lich_su_don` ra đúng diff & người sửa (**BR06**, **BR13**) |
| `NghiepVuIntegrationTest` | 3 | Đặt lịch trùng trả HTTP 409 (**BR01**); chạy trọn luồng 6 bước (Đặt lịch → Bắt đầu → Chỉ định CLS → Kê đơn → Kết thúc → Xuất kho FEFO chọn đúng lô hạn gần nhất → Lập hóa đơn `sp_lap_hoa_don` khớp chính xác `tienKham=150000`, `tienCls=100000`, `tienThuoc=100000`, `bhytChiTra=160000`, `tongTien=190000` → Thanh toán → Thanh toán lại bị **BR14** chặn 409); kiểm tra `/v3/api-docs` đủ 6 đường dẫn |
| `SecurityAndBusinessRulesIntegrationTest` | 10 | 3 ca phân quyền RBAC **403** (`HANH_CHINH` kê đơn, `BAC_SI` xuất kho/lập hóa đơn, `DUOC_SI`/`BAC_SI` xem audit); 1 ca **401** thiếu JWT; lô hết hạn bị `sp_xuat_kho_fefo` chặn 409 (**BR04/BR11**); bác sĩ khác sửa ca khám bị chặn 403 (**BR12**); sửa đơn đã xuất bị chặn 409 (**BR05**); mã BHYT sai định dạng bị chặn (**BR08**); ngày sinh tương lai bị chặn (**BR15**); kiểm tra trang chủ `/`, `/index.html` và CORS preflight |
| **Tổng cộng** | **21** | **21/21 PASS (`BUILD SUCCESS`)** |

---

## 7.7. Đóng gói và Triển khai trên máy sạch với Docker Compose

1. **`app/Dockerfile` (Multi-stage build):**
   - Giai đoạn `builder` (`eclipse-temurin:25-jdk`): nạp phụ thuộc Maven và đóng gói `hospital-management-0.0.1-SNAPSHOT.jar`.
   - Giai đoạn `runtime` (`eclipse-temurin:25-jre-alpine`): chạy dưới tài khoản không đặc quyền `appuser`, tích hợp `HEALTHCHECK` kiểm tra `/api/health`.
2. **`docker-compose.yml` (3 service theo chuỗi phụ thuộc `service_healthy`):**
   - `postgres-db` (PostgreSQL 18 + init `01_roles.sh`) → `app` (Spring Boot + Flyway `database/migrations/`) → `db-seed` (tự động nạp `01_danh_muc.sql` và `02_giao_dich.sql` một lần duy nhất).
3. **Quản lý bí mật an toàn:** Mọi thông tin nhạy cảm (`POSTGRES_PASSWORD`, `APP_DB_PASSWORD`, `JWT_SECRET`) đọc từ file `.env` cục bộ (được khai báo trong `.gitignore`); kho mã chỉ chứa `.env.example` với giá trị giữ chỗ.
4. **Quy trình chạy trên máy sạch:** Chỉ cần Git và Docker Desktop với 4 lệnh (`git clone`, `cd`, `cp .env.example .env`, `docker compose up -d --build`) là toàn bộ hệ thống sẵn sàng phục vụ tại `http://localhost:8080/` và `http://localhost:8080/swagger-ui.html`.
