# TV3 – Tuần 1: Rà use case bác sĩ, 20 câu hỏi nghiệp vụ và giả mã trigger

**Đồ án:** Hệ thống quản lý bệnh viện – DT01  
**Nhóm:** 1 – Lớp 75DCHT23  
**Thành viên:** Lương Tiến Dũng (TV3 – Lập trình CSDL)

## 1. Rà soát Use Case bác sĩ

Theo `docs/specifications.md`, trong phạm vi Issue #7, TV3 rà soát UC06–UC10, UC17, UC19 và UC21.

| UC | Tên | Điều kiện và luồng chính | Kết quả |
|---|---|---|---|
| UC06 | Xem hàng đợi khám | Bác sĩ đăng nhập ca trực; xem bệnh nhân chờ tại phòng khám của mình trong ngày, sắp theo số thứ tự tiếp đón. | Hiển thị danh sách chờ. |
| UC07 | Khám bệnh & ghi chẩn đoán | Ca khám `CHO_KHAM`; bác sĩ phụ trách bắt đầu khám, chuyển sang `DANG_KHAM`, ghi tiền sử, triệu chứng và chẩn đoán. | Ca khám đang được xử lý. |
| UC08 | Chỉ định dịch vụ CLS | Ca khám `DANG_KHAM`; bác sĩ phụ trách chọn xét nghiệm/chẩn đoán hình ảnh. | Các chỉ định ở `CHO_THUC_HIEN`. |
| UC09 | Xem kết quả CLS | Kỹ thuật viên đã nhập kết quả; chỉ định `CO_KET_QUA`. | Bác sĩ xem chỉ số/kết luận. |
| UC10 | Kê đơn thuốc điện tử | Ca khám `DANG_KHAM`, do bác sĩ hiện tại phụ trách, chưa có đơn còn hiệu lực; nhập thuốc, số lượng, liều, số ngày, cách dùng. | Đơn `CHO_XUAT`, số lượng thuốc được tạm giữ. |
| UC17 | Hủy chỉ định CLS | Chỉ hủy khi trạng thái `CHO_THUC_HIEN`; không hủy khi `DANG_THUC_HIEN`. | Chuyển `DA_HUY`, không tính tiền vào hóa đơn; ghi audit. |
| UC19 | Kết thúc ca khám | Ca khám `DANG_KHAM`, đã có chẩn đoán, không còn chỉ định `CHO_THUC_HIEN`/`DANG_THUC_HIEN`. | Chuyển `HOAN_THANH`, sẵn sàng lập hóa đơn. |
| UC21 | Sửa/hủy đơn thuốc chưa xuất | Đơn `CHO_XUAT`, ca khám `DANG_KHAM`; bác sĩ phụ trách sửa liều/số lượng hoặc hủy. | Cập nhật hoặc `DA_HUY`; điều chỉnh/giải phóng tạm giữ, ghi audit. |

### Quy tắc nghiệp vụ cần tuân thủ
- **BR02:** Chỉ chỉ định CLS hoặc kê đơn khi ca khám `DANG_KHAM`.
- **BR03:** Số lượng kê không vượt tồn khả dụng = tổng `so_luong_ton` của các lô còn hạn (`han_su_dung > CURRENT_DATE`) trừ tổng `so_luong` trong các đơn `CHO_XUAT` (tính động bằng `fn_ton_kha_dung`, không có cột `so_luong_tam_giu`); khóa dòng thuốc bằng `SELECT ... FOR UPDATE` để tránh kê đồng thời vượt tồn.
- **BR04:** Không kê/xuất thuốc hết hạn hoặc không còn tồn.
- **BR05:** Đơn `DA_XUAT` và chi tiết đơn không được sửa/xóa.
- **BR06:** Sửa đơn/chi tiết đơn và hủy chỉ định CLS phải ghi audit JSONB.
- **BR09:** Chỉ hủy chỉ định `CHO_THUC_HIEN`, không hủy khi `DANG_THUC_HIEN`.
- **BR12:** Bác sĩ chỉ thao tác trên ca khám do mình phụ trách.
- **BR15:** Số lượng kê/chỉ định > 0; đơn giá không âm.

**Luồng chính:** UC06 → UC07 → (nếu cần) UC08 → KTV thực hiện UC18 → bác sĩ UC09 → UC10 → (nếu cần) UC21 → UC19. Nếu chỉ định nhầm/bệnh nhân từ chối, có thể UC17 khi chỉ định còn `CHO_THUC_HIEN`.

## 2. Danh sách 20 câu hỏi nghiệp vụ và phân công

Các câu dưới đây là đặc tả truy vấn. Khi viết SQL cần đối chiếu đúng tên bảng/cột trong migration thực tế.

### TV1 – Nguyễn Vân Anh
| STT | Câu hỏi | Dạng truy vấn |
|---|---|---|
| 1 | Liệt kê bệnh nhân đăng ký khám trong một ngày, kèm mã ca khám, số thứ tự, phòng khám và bác sĩ phụ trách. | JOIN ≥ 3 bảng |
| 2 | Thống kê số lượt khám từng bác sĩ trong tháng, chỉ lấy bác sĩ có số lượt ≥ ngưỡng. | GROUP BY + HAVING |
| 3 | Tìm bệnh nhân đã từng khám nhưng chưa từng có đơn thuốc. | NOT EXISTS |
| 4 | Liệt kê tất cả bác sĩ và số ca khám hoàn thành, kể cả bác sĩ chưa có ca hoàn thành. | LEFT OUTER JOIN |

### TV2 – Nguyễn Thị Thùy Dung
| STT | Câu hỏi | Dạng truy vấn |
|---|---|---|
| 5 | Tìm bệnh nhân có từ hai ca khám trở lên trong khoảng thời gian chọn. | GROUP BY + HAVING |
| 6 | Liệt kê dịch vụ CLS đã chỉ định, kèm bệnh nhân, bác sĩ chỉ định và tên dịch vụ. | JOIN ≥ 3 bảng |
| 7 | Tìm dịch vụ CLS chưa từng được chỉ định trong ca khám nào. | NOT EXISTS |
| 8 | Xếp hạng bác sĩ theo số ca khám hoàn thành trong từng khoa. | Window function (`RANK`) |

### TV3 – Lương Tiến Dũng
| STT | Câu hỏi | Dạng truy vấn |
|---|---|---|
| 9 | Liệt kê đơn `CHO_XUAT`, kèm ca khám, bệnh nhân, bác sĩ kê và tổng số lượng thuốc mỗi đơn. | JOIN nhiều bảng + GROUP BY |
| 10 | Tìm thuốc có tồn khả dụng bằng 0 hoặc dưới ngưỡng an toàn (tổng tồn lô còn hạn trừ số lượng tạm giữ). | JOIN + GROUP BY + HAVING |
| 11 | Với mỗi thuốc, tìm đơn `CHO_XUAT` được tạo gần nhất; hiển thị mã đơn, thời điểm và số lượng kê. | Truy vấn con tương quan |
| 12 | Liệt kê ca khám của một bác sĩ, kể cả ca chưa có đơn thuốc; hiển thị bệnh nhân và trạng thái đơn nếu có. | LEFT OUTER JOIN |

### TV4 – Phùng Thị Minh Ánh
| STT | Câu hỏi | Dạng truy vấn |
|---|---|---|
| 13 | Thống kê tồn thuốc theo nhóm, chỉ lấy nhóm có tổng tồn lớn hơn ngưỡng. | GROUP BY + HAVING |
| 14 | Liệt kê lô thuốc còn hạn theo hạn dùng tăng dần để phục vụ FEFO. | JOIN + ORDER BY |
| 15 | Tìm thuốc chưa từng xuất hiện trong chi tiết đơn thuốc. | NOT EXISTS |
| 16 | Tính tổng thuốc đã xuất theo tháng và xếp hạng các tháng giảm dần. | Window function |

### TV5 – Đinh Tuấn Cường
| STT | Câu hỏi | Dạng truy vấn |
|---|---|---|
| 17 | Liệt kê hóa đơn cùng bệnh nhân, ca khám, bác sĩ và tổng tiền thuốc/dịch vụ. | JOIN ≥ 3 bảng |
| 18 | Tìm bệnh nhân có hóa đơn đã thanh toán nhưng không có khoản chi phí thuốc. | Truy vấn con tương quan hoặc NOT EXISTS |
| 19 | Truy xuất cây phân cấp khoa/phòng từ một khoa gốc, hiển thị các cấp trực thuộc (nếu schema có quan hệ cha–con). | CTE đệ quy |
| 20 | Liệt kê bác sĩ chưa từng kết thúc ca khám nào trong tháng chọn. | NOT EXISTS |

### Đối chiếu các dạng bắt buộc
- JOIN ≥ 3 bảng: 1, 6, 9, 17.
- OUTER JOIN: 4, 12.
- GROUP BY + HAVING: 2, 5, 9, 10, 13.
- Truy vấn con tương quan: 11, 18.
- CTE và CTE đệ quy: 19.
- Window function: 8, 16.
- NOT EXISTS: 3, 7, 15, 18, 20.

**Lưu ý:** Câu 19 chỉ dùng nếu schema có quan hệ phân cấp khoa/phòng. Nếu không có, nhóm cần thay bằng nghiệp vụ đệ quy thực sự được schema hỗ trợ, không tự ý thêm cấu trúc ngoài thiết kế.

## 3. Giả mã trigger BR03 – Chặn kê đơn vượt tồn

**Công thức:** `Tồn khả dụng = tổng tồn các lô còn hạn - tổng số lượng đang tạm giữ trong đơn CHO_XUAT`.

```text
TRIGGER BEFORE INSERT OR UPDATE ON chi_tiet_don_thuoc
FOR EACH ROW
BEGIN
    IF NEW.so_luong <= 0 THEN
        RAISE EXCEPTION 'Số lượng kê phải lớn hơn 0';
    END IF;

    -- Khóa dòng thuốc để tuần tự hóa giao dịch cùng thuốc
    SELECT thuoc_id
    FROM thuoc
    WHERE thuoc_id = NEW.thuoc_id
    FOR UPDATE;

    tong_ton = SUM(so_luong_ton)
               FROM lo_thuoc
               WHERE thuoc_id = NEW.thuoc_id
                 AND han_su_dung >= CURRENT_DATE;

    tong_tam_giu = SUM(ct.so_luong)
                   FROM chi_tiet_don_thuoc ct
                   JOIN don_thuoc dt ON dt.don_thuoc_id = ct.don_thuoc_id
                   WHERE ct.thuoc_id = NEW.thuoc_id
                     AND dt.trang_thai = 'CHO_XUAT';

    IF thao_tac = UPDATE THEN
        -- Không tính trùng số lượng cũ của chính dòng đang sửa
        tong_tam_giu = tong_tam_giu - OLD.so_luong;
    END IF;

    ton_kha_dung = tong_ton - tong_tam_giu;

    IF NEW.so_luong > ton_kha_dung THEN
        RAISE EXCEPTION
          'BR03: Thuốc chỉ còn % đơn vị khả dụng', ton_kha_dung;
    END IF;

    RETURN NEW;
END;
```

**Giải thích:** `FOR UPDATE` khóa bản ghi thuốc. Nếu hai bác sĩ cùng kê một thuốc, giao dịch sau phải chờ giao dịch trước; sau đó tính lại tồn khả dụng. Nếu không đủ, trigger báo lỗi và giao dịch kê đơn phải rollback. Khi `UPDATE`, phải trừ số lượng cũ của dòng hiện tại khỏi tổng tạm giữ trước khi kiểm tra số lượng mới.

## 4. Giả mã trigger BR06 – Audit JSONB

**Mục tiêu:** Tự động ghi lại thay đổi đơn thuốc, chi tiết đơn thuốc và thao tác hủy chỉ định CLS. Lưu bảng, loại thao tác, người thực hiện, thời điểm và trạng thái cũ/mới bằng JSONB.

```text
TRIGGER AFTER UPDATE OR DELETE ON bảng_cần_audit
FOR EACH ROW
BEGIN
    current_user_id =
        current_setting('app.current_user_id', true);

    IF thao_tac = UPDATE THEN
        operation = 'UPDATE';
        old_data = to_jsonb(OLD);
        new_data = to_jsonb(NEW);
    ELSE IF thao_tac = DELETE THEN
        operation = 'DELETE';
        old_data = to_jsonb(OLD);
        new_data = NULL;
    END IF;

    data_changes = JSONB_OBJECT(
        'old', old_data,
        'new', new_data
    );

    INSERT INTO audit_log(
        table_name, operation, user_id, changed_at, data_changes
    )
    VALUES (
        tên_bảng_hiện_tại,
        operation,
        current_user_id,
        CURRENT_TIMESTAMP,
        data_changes
    );

    IF thao_tac = DELETE THEN
        RETURN OLD;
    ELSE
        RETURN NEW;
    END IF;
END;
```

### Hủy chỉ định CLS
Nếu hủy bằng cách cập nhật trạng thái `CHO_THUC_HIEN` → `DA_HUY`, trigger `AFTER UPDATE` ghi được cả `OLD` và `NEW`. Phải chặn hủy nếu trạng thái cũ là `DANG_THUC_HIEN` theo BR09. Cách cập nhật trạng thái giúp giữ lịch sử chỉ định tốt hơn xóa vật lý.

### Thiết lập người dùng và bảo vệ audit
Đầu mỗi transaction ứng dụng đặt ngữ cảnh:

```sql
SELECT set_config('app.current_user_id', '<id_tai_khoan>', true);
```

Trigger đọc bằng:

```sql
current_setting('app.current_user_id', true)
```

Không cấp quyền sửa/xóa audit cho người dùng ứng dụng:

```sql
REVOKE UPDATE, DELETE ON audit_log FROM PUBLIC;
```

Cần thu hồi quyền tương ứng ở từng role ứng dụng nếu đã được cấp trực tiếp hoặc qua role nhóm. Quyền ghi log nên chỉ được cấp cho cơ chế ghi audit phù hợp.

## 5. Checklist nghiệm thu phần TV3

- [ ] Rà soát UC06, UC07, UC08, UC09, UC10, UC17, UC19, UC21.
- [ ] Có đủ 20 câu hỏi nghiệp vụ.
- [ ] Chia 4 câu cho mỗi thành viên.
- [ ] Bao phủ đủ các dạng truy vấn bắt buộc.
- [ ] Giả mã BR03 có khóa dòng thuốc `FOR UPDATE`.
- [ ] Giả mã BR06 lưu dữ liệu cũ/mới bằng JSONB.
- [ ] Đối chiếu tên bảng/cột thực tế với TV2 trước khi viết SQL chạy được.
- [ ] Thống nhất với TV4 về luồng tồn kho và quyền ghi audit.

## 6. Ghi chú triển khai

`specifications.md` mô tả yêu cầu nghiệp vụ, không thay thế schema/migration cuối cùng. Vì vậy 20 câu ở trên là **đặc tả truy vấn, chưa phải SQL đã kiểm thử**. Trước khi đưa vào `database/queries.sql`, cần đối chiếu tên bảng, khóa ngoại và tên cột với migration thực tế. Giả mã BR03/BR06 cũng cần được chuyển thành PL/pgSQL và kiểm thử trên PostgreSQL.

## 7. Nguồn tham chiếu
- `docs/specifications.md`: Chương 2.1–2.7; UC06–UC21; BR02, BR03, BR06, BR09, BR12; vòng đời trạng thái.
- GitHub Issue #7: `[Tuần 1] TV3 – Rà use case bác sĩ, soạn 20 câu hỏi nghiệp vụ, giả mã trigger`.
