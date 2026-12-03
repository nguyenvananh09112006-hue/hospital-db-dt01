# Kịch bản kiểm thử lỗi đồng thời (Concurrency Scenarios) - DT01
## 1. Kịch bản trọng tâm (BR03): Hai bác sĩ cùng kê một loại thuốc khi tồn kho sắp hết
- **Mục tiêu:** Đảm bảo hệ thống không cho phép kê đơn vượt quá số lượng tồn kho khả dụng khi có nhiều bác sĩ thao tác đồng thời.
- **Điều kiện ban đầu:**
  - Thuốc Paracetamol 500mg (`THUOC_01`) hiện chỉ còn tổng tồn kho khả dụng là **5 viên**.
  - Bác sĩ 1 kê **4 viên**; Bác sĩ 2 kê **4 viên**.
- **Diễn biến đồng thời:**
  - **T1:** Bác sĩ 1 mở đơn thuốc, hệ thống hiển thị `THUOC_01` còn **5 viên** khả dụng.
  - **T2:** Cùng lúc, Bác sĩ 2 cũng mở đơn thuốc và thấy `THUOC_01` còn **5 viên** khả dụng.
  - **T3:** Cả hai bác sĩ đều đã đọc tồn kho khả dụng (**5 viên**) và lần lượt xác nhận lưu đơn thuốc trước khi giao dịch nào được commit (Bác sĩ 1 gửi lưu trước, Bác sĩ 2 gửi lưu ngay sau đó khi giao dịch 1 chưa commit).
  - **T4:** Giao dịch 1 được **commit**, tồn kho khả dụng trừ đi 4 (còn **1 viên**).
  - **T5:** Giao dịch 2 tiến hành **commit** (nếu chưa kiểm soát đồng thời thì dẫn đến ghi đè/vượt tồn; nếu có khóa/kiểm tra tồn trước commit thì giao dịch 2 bị chặn do không đủ số lượng khả dụng).
- **Lỗi xảy ra nếu chưa xử lý đồng thời (Race Condition):**
  - Cả hai giao dịch đều đọc giá trị tồn kho ban đầu là **5 viên** ở mức cô lập mặc định (`READ COMMITTED`) mà không khóa dòng dữ liệu, dẫn đến tổng số lượng kê là **8 viên** (vượt quá tồn kho thực tế).
- **Hướng khắc phục & Kết quả mong đợi:**
  - Khóa dòng bản ghi thuốc (`SELECT ... FOR UPDATE`) trước khi tính tồn kho khả dụng và kiểm tra điều kiện trong trigger/transaction.
  - Đơn thuốc của Bác sĩ 1 được lưu thành công; giao dịch của Bác sĩ 2 bị chặn và trả về ngoại lệ/thông báo không đủ số lượng thuốc tồn kho.

---

## 2. Kịch bản bổ sung (BR11): Hai dược sĩ cùng xuất lô thuốc cuối cùng
- **Mục tiêu:** Ngăn chặn hiện tượng mất cập nhật (`Lost Update`) hoặc trừ tồn kho âm khi hai dược sĩ cùng thực hiện xuất kho từ cùng một lô thuốc cuối cùng.
- **Điều kiện ban đầu:**
  - Lô thuốc `LO_2026_01` của thuốc kháng sinh Amoxicillin hiện còn tồn đúng **10 hộp**.
  - Dược sĩ 1 cần xuất **8 hộp**; Dược sĩ 2 cần xuất **6 hộp**.
- **Diễn biến đồng thời:**
  - **T1:** Dược sĩ 1 và Dược sĩ 2 cùng mở màn hình xuất kho theo lô, cả hai đều thấy lô `LO_2026_01` còn **10 hộp**.
  - **T2:** Dược sĩ 1 nhập số lượng xuất **8 hộp** và gửi lệnh xuất kho.
  - **T3:** Gần như cùng thời điểm, Dược sĩ 2 nhập số lượng xuất **6 hộp** và gửi lệnh xuất kho.
- **Lỗi xảy ra nếu chưa xử lý đồng thời:**
  - Giao dịch sau ghi đè kết quả của giao dịch trước (`Lost Update`) hoặc trừ thẳng số lượng làm lô thuốc bị âm (**-4 hộp**), gây sai lệch tồn kho và dữ liệu cấp phát thuốc.
- **Hướng khắc phục & Kết quả mong đợi:**
  - Sử dụng khóa mức dòng (`SELECT ... FOR UPDATE`) trên bản ghi lô thuốc trong giao dịch xuất kho và kiểm tra số lượng tồn trước khi cập nhật.
  - Dược sĩ 1 xuất thành công **8 hộp** (lô `LO_2026_01` còn **2 hộp**); giao dịch của Dược sĩ 2 bị chặn, báo lỗi lô thuốc không đủ số lượng để xuất và yêu cầu chọn lô khác hoặc hủy thao tác.
