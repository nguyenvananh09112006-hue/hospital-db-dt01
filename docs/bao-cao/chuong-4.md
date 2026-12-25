# CHƯƠNG 4. CÀI ĐẶT CƠ SỞ DỮ LIỆU

> **Phạm vi tài liệu (TV3 – Phần 1):** Cài đặt cấu trúc và ràng buộc toàn vẹn, View, Hàm, Thủ tục lưu trữ (giao dịch & xử lý lỗi) và Trigger nghiệp vụ — trọng tâm phân tích sâu yêu cầu riêng **DT01: BR03 (chặn kê vượt tồn kho)** và **BR06 (truy vết lịch sử sửa đơn qua Audit JSONB)**.  
> *(Phần cuối chương về **Phân quyền CSDL – RBAC & `R__phan_quyen.sql`** sẽ được ghép chung với phần báo cáo của TV4.)*

---

## 4.1. Kiến trúc triển khai và quản lý phiên bản (Flyway Migrations)

Toàn bộ lược đồ và đối tượng lập trình CSDL được triển khai trên **PostgreSQL 18** và quản lý phiên bản tự động bằng **Flyway** trong thư mục `database/migrations/`, đảm bảo có thể dựng lại CSDL từ trạng thái trống một cách nhất quán trên máy phát triển, Docker và môi trường kiểm thử Testcontainers:

| Phiên bản | File migration | Nội dung chính | Phụ trách |
| --- | --- | --- | :---: |
| `V1` | `V1__init_schema.sql` | 21 bảng chuẩn hóa 3NF, khóa chính, khóa ngoại (`ON DELETE RESTRICT`), `CHECK`, `UNIQUE` | TV1, TV2 |
| `V2` | `V2__don_thuoc_hieu_luc.sql` | Partial unique index `uq_don_thuoc_ca_kham_hieu_luc` (mỗi ca khám tối đa 1 đơn chưa hủy) | TV2 |
| `V3` | `V3__ke_don_ton_kho.sql` | `fn_ton_kha_dung`, trigger **BR03** (`trg_chan_ke_vuot_ton`), thủ tục `sp_ke_don` | TV3 |
| `V3_1` | `V3_1__br05_don_da_xuat.sql` | Trigger **BR05** khóa vĩnh viễn đơn thuốc đã xuất (`DA_XUAT`) | TV1 |
| `V4` | `V4__audit_log.sql` | Trigger **BR06** (`fn_ghi_audit`), hàm `fn_lich_su_don`, 2 chỉ mục truy vết | TV3 |
| `V5` | `V5__hoa_don_va_rang_buoc.sql` | Hàm `fn_tinh_vien_phi`, thủ tục `sp_lap_hoa_don` (**BR07**), trigger **BR14**, **BR15** | TV2 |
| `V6` | `V6__xuat_kho_va_nghiep_vu_bac_si.sql` | Thủ tục `sp_xuat_kho_fefo` (**BR11**), view `v_thuoc_kha_dung` (**BR04**), trigger **BR02, BR04, BR09, BR12** | TV3 |
| `V7` | `V7__view_phan_quyen.sql` | View ẩn danh `v_ho_so_benh_nhan_an_danh` (**BR13**) | TV4 |
| `V8` | `V8__views_bao_cao.sql` | View `v_hang_doi_bac_si`, `v_doanh_thu_thang` | TV1 |
| `V9` | `V9__chi_muc_kho_va_audit.sql` | 2 Covering index cho kho thuốc/đơn thuốc + 1 GIN index cho `audit_log.data_changes` | TV3 |
| `R` | `R__phan_quyen.sql` | Vai trò CSDL (`role_admin`, `role_receptionist`, `role_doctor`, `role_pharmacist`, `role_technician`) và `GRANT`/`REVOKE` | TV4 |

---

## 4.2. Cài đặt ràng buộc toàn vẹn (Integrity Constraints)

Hệ thống phân tầng ràng buộc theo nguyên tắc **"ưu tiên ràng buộc khai báo (declarative) trước, chỉ dùng trigger khi cần kiểm tra liên bảng hoặc phụ thuộc trạng thái phiên"**:

1. **Ràng buộc thực thể & miền giá trị (`PRIMARY KEY`, `NOT NULL`, `CHECK`):**
   - Toàn bộ bảng sử dụng khóa chính thay thế `BIGSERIAL`, mã nghiệp vụ duy nhất (`ma_benh_nhan`, `ma_ca_kham`, `ma_don_thuoc`, `ma_hoa_don`).
   - Miền trạng thái được khóa chặt bằng `CHECK (... IN (...))`: `ca_kham` (`CHO_KHAM`, `DANG_KHAM`, `HOAN_THANH`, `DA_HUY`), `don_thuoc` (`CHO_XUAT`, `DA_XUAT`, `DA_HUY`), `hoa_don` (`CHO_THANH_TOAN`, `DA_THANH_TOAN`, `DA_HUY`), số lượng tồn `so_luong_ton >= 0`, số lượng kê `so_luong > 0`.
2. **Ràng buộc tham chiếu (`FOREIGN KEY`):**
   - Mọi khóa ngoại đều cấu hình `ON DELETE RESTRICT` để ngăn xóa nhầm dữ liệu lịch sử y tế (bệnh nhân, ca khám, thuốc, lô thuốc).
3. **Ràng buộc duy nhất có điều kiện (Partial Unique Index – `V2`):**
   - `CREATE UNIQUE INDEX uq_don_thuoc_ca_kham_hieu_luc ON don_thuoc (ca_kham_id) WHERE trang_thai <> 'DA_HUY';` đảm bảo mỗi ca khám chỉ có tối đa một đơn thuốc hiệu lực ngay cả khi có nhiều yêu cầu đồng thời.

---

## 4.3. Cài đặt View nghiệp vụ và báo cáo

Hệ thống cài đặt **4 View** phục vụ tách biệt quyền truy cập dữ liệu và tổng hợp báo cáo:

1. **`v_thuoc_kha_dung` (`V6`, BR04):**
   - Dùng `CROSS JOIN LATERAL (SELECT fn_ton_kha_dung(t.thuoc_id) AS ton_kha_dung)` để hiển thị danh sách thuốc đang hoạt động (`is_active = TRUE`) còn tồn khả dụng `> 0`.
   - Bác sĩ chỉ truy vấn qua view này, không thấy giá nhập, thông tin nhà cung cấp hay danh sách lô hết hạn.
2. **`v_ho_so_benh_nhan_an_danh` (`V7`, BR13):**
   - Gắn `WITH (security_barrier = true)` để che thông tin nhạy cảm (`cccd`, `so_dien_thoai`, `dia_chi`) đối với dược sĩ và kỹ thuật viên.
3. **`v_hang_doi_bac_si` (`V8`, UC06/BR12):**
   - Gắn `WITH (security_barrier = true)`, lọc tự động các ca `CHO_KHAM` và `DANG_KHAM` của đúng bác sĩ đang đăng nhập qua biến phiên `app.current_user_id`, ưu tiên ca `DANG_KHAM` lên đầu.
4. **`v_doanh_thu_thang` (`V8`):**
   - Tổng hợp số hóa đơn, tiền khám, tiền CLS, tiền thuốc, BHYT chi trả và tổng doanh thu từ các hóa đơn `DA_THANH_TOAN` theo tháng và khoa phòng.

---

## 4.4. Cài đặt Hàm lưu trữ (Stored Functions)

| Hàm | File | Chức năng & Thiết kế kỹ thuật |
| --- | --- | --- |
| `fn_ton_kha_dung(p_thuoc_id)` | `V3` | Hàm `LANGUAGE sql STABLE SECURITY DEFINER`, tính tồn khả dụng động bằng hiệu giữa tổng `so_luong_ton` các lô còn hạn (`han_su_dung > CURRENT_DATE`) và tổng `so_luong` các dòng đơn ở trạng thái `CHO_XUAT`. |
| `fn_lich_su_don(p_don_thuoc_id)` | `V4` | Hàm trả bảng (`RETURNS TABLE`), kết hợp `CTE` và `CROSS JOIN LATERAL jsonb_each(...)` để tách mỗi trường bị sửa trong `audit_log.data_changes` thành một dòng rõ ràng (`thoi_diem`, `nguoi_sua`, `ten_bang`, `hanh_dong`, `truong`, `gia_tri_cu`, `gia_tri_moi`). |
| `fn_tinh_vien_phi(p_ca_kham_id)` | `V5` | Tính `tien_kham`, `tien_cls` (loại trừ `DA_HUY`), `tien_thuoc` (chỉ tính `DA_XUAT`) và `bhyt_chi_tra` dựa trên thẻ BHYT còn hiệu lực có mức hưởng cao nhất tại ngày khám. |
| `fn_bac_si_dang_nhap()` | `V6` | Đọc `current_setting('app.current_user_id', true)` (= `tai_khoan_id`), đối chiếu `tai_khoan` và `vai_tro` để trả về `nhan_vien_id` nếu người dùng là `BAC_SI` đang hoạt động; trả `NULL` khi chạy seed/admin. |

> **An toàn `SECURITY DEFINER`:** Toàn bộ hàm/thủ tục dùng `SECURITY DEFINER` đều cố định `SET search_path = public, pg_temp` để chống tấn công đánh tráo đối tượng qua `search_path`.

---

## 4.5. Cài đặt Thủ tục lưu trữ (Stored Procedures) – Giao dịch & Xử lý lỗi

### 4.5.1. Thủ tục kê đơn `sp_ke_don` (`V3` – BR02, BR03, BR12)
- **Đầu vào / đầu ra:** `(p_ca_kham_id, p_bac_si_id, p_ds_thuoc JSONB, p_loi_dan, INOUT p_don_thuoc_id)`.
- **Kiểm tra tiền điều kiện:** Danh sách thuốc phải là mảng JSON không rỗng, không trùng `thuoc_id`; ca khám phải ở trạng thái `DANG_KHAM` (BR02), đúng bác sĩ phụ trách (BR12) và chưa có đơn hiệu lực.
- **Chống deadlock khi đồng thời:** Các dòng thuốc trong mảng JSON được duyệt theo `ORDER BY x.thuoc_id` trước khi chèn vào `chi_tiet_don_thuoc`. Nhờ đó, hai bác sĩ kê đồng thời nhiều loại thuốc giống nhau luôn khóa dòng `thuoc` theo cùng một thứ tự tăng dần.
- **Giao dịch & xử lý lỗi (`BEGIN ... EXCEPTION WHEN OTHERS`):**
  - Toàn bộ thao tác tạo `don_thuoc` và chèn các dòng `chi_tiet_don_thuoc` nằm trong một subtransaction block.
  - Nếu bất kỳ dòng thuốc nào vi phạm tồn kho (`BR03:`), trigger `trg_chan_ke_vuot_ton` ném ngoại lệ; khối `EXCEPTION` đặt `p_don_thuoc_id := NULL`, hoàn tác toàn bộ đơn vừa tạo và giữ nguyên tiền tố `BR03:` để tầng ứng dụng ánh xạ thành HTTP `409 Conflict`.

### 4.5.2. Thủ tục xuất kho FEFO `sp_xuat_kho_fefo` (`V6` – BR04, BR11)
- **Đầu vào:** `(p_don_thuoc_id, p_duoc_si_id)`.
- **Cơ chế khóa đồng thời & phân bổ FEFO (First Expired, First Out):**
  1. Khóa bản ghi đơn thuốc bằng `SELECT trang_thai FROM don_thuoc WHERE don_thuoc_id = p_don_thuoc_id FOR UPDATE` để chặn hai dược sĩ cùng xuất một đơn.
  2. Duyệt từng dòng thuốc của đơn theo `ORDER BY thuoc_id` để đảm bảo thứ tự khóa nhất quán.
  3. Với mỗi thuốc, khóa các lô còn hạn và còn tồn theo thứ tự hết hạn sớm nhất trước:
     ```sql
     SELECT lo_thuoc_id, so_luong_ton
     FROM lo_thuoc
     WHERE thuoc_id = v_dong.thuoc_id
       AND han_su_dung > CURRENT_DATE
       AND so_luong_ton > 0
     ORDER BY han_su_dung, lo_thuoc_id
     FOR UPDATE
     ```
  4. Lần lượt trích `v_lay := LEAST(v_can, v_lo.so_luong_ton)`, ghi vào `chi_tiet_xuat_lo` **trước** (để trigger `trg_br04_xuat_lo` xác thực tồn lô và hạn dùng) rồi mới trừ `lo_thuoc.so_luong_ton`.
  5. Nếu duyệt hết các lô còn hạn mà `v_can > 0` → ném lỗi `BR11: Thuốc ... không đủ tồn ở các lô còn hạn, còn thiếu ...`.
  6. Khi xuất đủ tất cả các dòng, cập nhật `don_thuoc` sang `trang_thai = 'DA_XUAT'`, ghi `duoc_si_xuat_id` và `thoi_gian_xuat = NOW()`.
- **Hoàn tác toàn phần:** Khối `EXCEPTION WHEN OTHERS` bắt mọi lỗi (thiếu hàng, hết hạn, đơn sai trạng thái), hoàn tác toàn bộ các dòng `chi_tiet_xuat_lo` và trả lại nguyên trạng `so_luong_ton` cũng như trạng thái `CHO_XUAT` của đơn.

### 4.5.3. Thủ tục lập hóa đơn `sp_lap_hoa_don` (`V5` – BR07, BR14)
- Khóa dòng `ca_kham FOR UPDATE`, xác nhận trạng thái `HOAN_THANH`, thu ngân đang hoạt động và chưa có hóa đơn hiệu lực.
- Gọi `fn_tinh_vien_phi(p_ca_kham_id)`, kiểm tra `tong_tien >= 0`, sinh mã hóa đơn từ `seq_hoa_don_ma` và chèn bản ghi `CHO_THANH_TOAN`. Mọi lỗi được bắt qua `GET STACKED DIAGNOSTICS` và truyền nguyên mã lỗi SQLSTATE ra ngoài.

---

## 4.6. Cài đặt Trigger nghiệp vụ – Trọng tâm BR03 và BR06

### 4.6.1. Phân tích sâu BR03 – Chặn kê đơn vượt tồn kho khả dụng (`V3`)

**Bài toán đặt ra:** Trong hệ thống bệnh viện, từ lúc bác sĩ kê đơn (`CHO_XUAT`) đến khi dược sĩ thực xuất kho (`DA_XUAT`) luôn có độ trễ. Nếu chỉ so sánh với `lo_thuoc.so_luong_ton`, nhiều bác sĩ có thể cùng kê vượt lượng thuốc thực tế có thể xuất. Hơn nữa, một ràng buộc `CHECK` không thể tham chiếu sang bảng khác.

**Giải pháp thiết kế của nhóm (QĐ02 – Tính tồn khả dụng động):**
- **Không** lưu cột dư thừa `so_luong_tam_giu` (tránh nguy cơ lệch dữ liệu khi sửa/hủy đơn), mà tính trực tiếp bằng hàm `fn_ton_kha_dung(p_thuoc_id)`:
  $$\text{Tồn khả dụng} = \sum_{\text{lô còn hạn}} \text{lo\_thuoc.so\_luong\_ton} - \sum_{\text{đơn CHO\_XUAT}} \text{chi\_tiet\_don\_thuoc.so\_luong}$$
- Trigger `trg_chan_ke_vuot_ton` (`BEFORE INSERT OR UPDATE OF so_luong, thuoc_id ON chi_tiet_don_thuoc`) thực hiện 4 bước chặt chẽ:
  1. Bỏ qua nếu đơn không ở trạng thái `CHO_XUAT` (đơn `DA_XUAT` đã do `BR05` chặn trước).
  2. **Khóa bi quan theo từng loại thuốc:** `SELECT ten_thuoc FROM thuoc WHERE thuoc_id = NEW.thuoc_id FOR UPDATE`. Nhờ khóa ở mức dòng `thuoc`, hai bác sĩ kê đồng thời cùng một loại thuốc phải tuần tự hóa; giao dịch sau luôn tính tồn sau khi giao dịch trước `COMMIT` hoặc `ROLLBACK`, triệt tiêu hoàn toàn lỗi *race condition* (kê âm tồn).
  3. **Xử lý trường hợp `UPDATE` cùng thuốc:** Vì số lượng cũ (`OLD.so_luong`) đang nằm trong phần tạm giữ đã bị trừ bởi `fn_ton_kha_dung`, hàm cộng bù `v_ton := v_ton + OLD.so_luong` trước khi so sánh với `NEW.so_luong`.
  4. Nếu `NEW.so_luong > v_ton`, ném lỗi chuẩn `BR03: Thuốc <tên> chỉ còn <N> đơn vị khả dụng, không đủ kê <M>`.

### 4.6.2. Phân tích sâu BR06 – Truy vết lịch sử sửa đơn thuốc qua Audit JSONB (`V4`)

**Bài toán đặt ra:** Mọi thay đổi (`UPDATE`/`DELETE`) trên đơn thuốc, chi tiết đơn thuốc và chỉ định CLS phải được lưu vết tự động ở tầng CSDL để chống gian lận, không phụ thuộc vào việc ứng dụng có nhớ gọi hàm ghi log hay không, và phải truy xuất được chính xác *ai sửa, lúc nào, trường nào đổi từ giá trị cũ sang giá trị mới*.

**Giải pháp thiết kế:**
1. **Một hàm trigger dùng chung cho nhiều bảng (`fn_ghi_audit`):**
   - Nhận tên cột khóa chính qua tham số trigger `TG_ARGV[0]` (`'don_thuoc_id'`, `'chi_tiet_dt_id'`, `'chi_tiet_cd_id'`).
   - Gắn `AFTER UPDATE OR DELETE` trên 3 bảng (`don_thuoc`, `chi_tiet_don_thuoc`, `chi_tiet_chi_dinh`), đảm bảo chỉ ghi log sau khi mọi kiểm tra hợp lệ `BEFORE` đã thành công.
2. **Cấu trúc cột JSONB `data_changes` chuẩn hóa:**
   ```json
   {
     "old": { "chi_tiet_dt_id": 15, "don_thuoc_id": 4, "thuoc_id": 2, "so_luong": 3 },
     "new": { "chi_tiet_dt_id": 15, "don_thuoc_id": 4, "thuoc_id": 2, "so_luong": 6 },
     "changed": {
       "so_luong": { "old": 3, "new": 6 }
     }
   }
   ```
   - Với `UPDATE`, hàm dùng `jsonb_each(v_old)` ghép với `jsonb_each(v_new)` lọc `WHERE o.value IS DISTINCT FROM n.value` để chỉ lưu các trường thực sự thay đổi vào khóa `"changed"`. Nếu câu lệnh `UPDATE` không làm thay đổi giá trị nào (`v_changed = '{}'`), trigger bỏ qua không ghi rác vào `audit_log`.
   - Người thực hiện được lấy từ biến phiên giao dịch `current_setting('app.current_user_id', true)::BIGINT` do backend Spring Boot thiết lập theo JWT của tài khoản đăng nhập.
3. **Phân quyền an toàn (`SECURITY DEFINER`):** Các role nghiệp vụ (`role_doctor`, `role_pharmacist`) không cần quyền `INSERT` trực tiếp trên `audit_log` và bị cấm `UPDATE`/`DELETE` bảng này, bảo đảm tính toàn vẹn của nhật ký kiểm toán.
4. **Truy vết nhanh (`fn_lich_su_don` + chỉ mục ở `V4` và `V9`):**
   - `idx_audit_log_truy_vet` tăng tốc tra cứu theo `(ten_bang, ban_ghi_id, thoi_diem DESC)`.
   - `idx_audit_log_ct_don_thuoc` (partial expression index trên `data_changes -> 'old' ->> 'don_thuoc_id'`) giúp `fn_lich_su_don(p_don_thuoc_id)` gom toàn bộ lịch sử sửa cả tiêu đề đơn lẫn các dòng thuốc con chỉ trong một truy vấn.
   - `idx_audit_log_data_changes_gin` (`V9`, `jsonb_path_ops`) tăng tốc các truy vấn lọc sâu trên JSONB như thống kê các đơn bị sửa số lượng trong tuần (`Q12`).

### 4.6.3. Tóm tắt các Trigger nghiệp vụ khác & Thứ tự thực thi

| Quy tắc | Trigger & File | Cơ chế bảo vệ |
| --- | --- | --- |
| **BR02** | `trg_br02_don_thuoc`, `trg_br02_chi_dinh` (`V6`) | Chỉ cho `INSERT` đơn thuốc hoặc chỉ định CLS khi `ca_kham.trang_thai = 'DANG_KHAM'`. |
| **BR04** | `trg_br04_xuat_lo` (`V6`) | Chốt chặn cuối trên `chi_tiet_xuat_lo`: cấm xuất lô hết hạn (`han_su_dung <= CURRENT_DATE`), sai thuốc với dòng đơn, hoặc vượt tồn lô. |
| **BR05** | `trg_br05_don_thuoc`, `trg_br05_chi_tiet_don_thuoc` (`V3_1`) | Khóa vĩnh viễn đơn `DA_XUAT` (dùng `FOR SHARE` trên `don_thuoc` để đồng bộ với giao dịch xuất kho). |
| **BR09** | `trg_br09_chi_dinh` (`V6`) | Chỉ cho phép hủy (`DA_HUY`) hoặc xóa chỉ định CLS khi đang ở trạng thái `CHO_THUC_HIEN`. |
| **BR12** | `trg_br12_*` trên 4 bảng (`V6`) | Khi người đăng nhập là `BAC_SI`, kiểm tra cả bản ghi `OLD` và `NEW` đều thuộc ca khám do chính bác sĩ đó phụ trách (`ca_kham.bac_si_id = fn_bac_si_dang_nhap()`). |
| **BR14** | `trg_br14_bao_ve_hoa_don` (`V5`) | Cấm sửa/xóa hóa đơn `DA_THANH_TOAN` hoặc `DA_HUY`; khi hủy bắt buộc nhập `ly_do_huy`. |
| **BR15** | `trg_br15_ngay_sinh` (`V5`) | Cấm nhập ngày sinh bệnh nhân lớn hơn `CURRENT_DATE`. |

**Thứ tự thực thi trên `chi_tiet_don_thuoc`:** Do PostgreSQL chạy các trigger `BEFORE` cùng loại theo thứ tự bảng chữ cái tên trigger, thứ tự thực thi được thiết kế có chủ đích:
`trg_br05_chi_tiet_don_thuoc` (chặn đơn đã xuất) → `trg_br12_chi_tiet_don_thuoc` (chặn sai bác sĩ) → `trg_chan_ke_vuot_ton` (kiểm tra tồn kho BR03) → sau cùng là `trg_audit_chi_tiet_don_thuoc` (`AFTER`, ghi BR06).

---

## 4.7. Phân quyền CSDL (Phần TV4 – ghép vào cuối Chương 4)

*(Mục này sẽ được ghép từ phần báo cáo phân quyền `R__phan_quyen.sql`, ma trận quyền 5 vai trò và kiểm thử bảo mật của TV4.)*
