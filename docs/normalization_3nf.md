# CHƯƠNG 3. CHỨNG MINH CHUẨN HÓA CƠ SỞ DỮ LIỆU 3NF

## 3.1. Mục đích và nguyên tắc chuẩn hóa

Chuẩn hóa cơ sở dữ liệu là quá trình tổ chức các bảng và thuộc tính nhằm hạn chế dư thừa dữ liệu, tránh các bất thường khi thêm, sửa, xóa dữ liệu và đảm bảo tính nhất quán của hệ thống.

Trong đề tài Hệ thống quản lý bệnh viện sử dụng PostgreSQL 18, nhóm xây dựng cơ sở dữ liệu gồm 21 bảng, phục vụ các nghiệp vụ quản lý tổ chức, nhân viên, bệnh nhân, lịch khám, khám chữa bệnh, dịch vụ cận lâm sàng, dược phẩm, nhập xuất kho, thanh toán và kiểm toán.

Quá trình chuẩn hóa được đánh giá theo các nguyên tắc:

**Chuẩn 1NF (First Normal Form):**

- Mỗi thuộc tính chứa một giá trị đơn theo miền giá trị được xác định.

- Không có nhóm thuộc tính lặp.

- Không lưu nhiều giá trị của cùng một thuộc tính trong một ô theo cách sử dụng thông thường của mô hình quan hệ.

**Chuẩn 2NF (Second Normal Form):**

- Đạt chuẩn 1NF.

- Mọi thuộc tính không khóa phải phụ thuộc đầy đủ vào mọi khóa ứng viên.

- Không tồn tại phụ thuộc bộ phận của thuộc tính không khóa vào một phần của khóa ghép.

**Chuẩn 3NF (Third Normal Form):**

- Đạt chuẩn 2NF.

- Với mọi phụ thuộc hàm không tầm thường X → A, X phải là siêu khóa hoặc A phải là thuộc tính khóa.

- Không tồn tại phụ thuộc bắc cầu không phù hợp giữa các thuộc tính không khóa.

**Chuẩn BCNF (Boyce-Codd Normal Form):**

- Với mọi phụ thuộc hàm không tầm thường X → A, X phải là siêu khóa.

- BCNF là dạng chuẩn nghiêm ngặt hơn 3NF. Mọi bảng đạt BCNF đều đạt 3NF.

Trong quá trình phân tích, nhóm sử dụng các ràng buộc PRIMARY KEY, UNIQUE, NOT NULL, FOREIGN KEY và CHECK trong PostgreSQL để xác định khóa, phụ thuộc hàm và tính toàn vẹn dữ liệu.

Đối với các dữ liệu được lưu trữ có chủ đích nhằm phục vụ nghiệp vụ, nhóm sẽ phân tích riêng lý do giữ lại và cơ chế kiểm soát tính nhất quán.

## 3.2. Chứng minh chuẩn hóa các bảng

### 3.2.1. Bảng vai trò (vai_tro)

**Mô tả:**

Bảng vai_tro lưu trữ thông tin các vai trò người dùng trong hệ thống, đồng thời ánh xạ vai trò ứng dụng với tên vai trò trong PostgreSQL.

**a. Tập phụ thuộc hàm**

Ký hiệu:

- A: vai_tro_id.

- B: ma_vai_tro.

- C: ten_vai_tro.

- D: db_role_name.

Tập phụ thuộc hàm:

F = {

- A → BCD;

- B → ACD;

- D → ABC.  
  }

Các phụ thuộc này được xác định từ PRIMARY KEY vai_tro_id và hai ràng buộc UNIQUE NOT NULL trên ma_vai_tro, db_role_name.

**b. Xác định khóa ứng viên**

Các khóa ứng viên:

- vai_tro_id.

- ma_vai_tro.

- db_role_name.

Cả ba thuộc tính đều xác định duy nhất một bản ghi.

**c. Chứng minh 1NF**

Mỗi thuộc tính trong bảng chứa một giá trị đơn. Mã vai trò, tên vai trò và tên vai trò trong PostgreSQL được lưu ở các cột riêng biệt.

Không tồn tại nhóm thuộc tính lặp.

Kết luận: Bảng vai_tro đạt 1NF.

**d. Chứng minh 2NF**

Các khóa ứng viên đều chỉ gồm một thuộc tính nên không thể xảy ra phụ thuộc bộ phận vào một phần khóa ghép.

Kết luận: Bảng vai_tro đạt 2NF.

**e. Chứng minh 3NF và BCNF**

Các phụ thuộc hàm không tầm thường đều có vế trái là khóa ứng viên. Do đó, vế trái của mỗi phụ thuộc đều là siêu khóa.

Không tồn tại phụ thuộc hàm vi phạm điều kiện BCNF.

Kết luận: Bảng vai_tro đạt BCNF, do đó đạt 3NF.

### 3.2.2. Bảng dịch vụ cận lâm sàng (dich_vu_cls)

**Mô tả:**

Bảng dich_vu_cls lưu trữ danh mục dịch vụ cận lâm sàng của bệnh viện như xét nghiệm, chẩn đoán hình ảnh và thăm dò chức năng.

**a. Tập phụ thuộc hàm**

Ký hiệu:

- A: dich_vu_cls_id.

- B: ma_dich_vu.

- C: ten_dich_vu.

- D: loai_dich_vu.

- E: don_gia.

- F: thuoc_bhyt.

- G: is_active.

Tập phụ thuộc hàm:

F = {

- A → BCDEFG;

- B → ACDEFG.  
  }

Trong đó A là khóa chính, B có ràng buộc UNIQUE và NOT NULL.

**b. Xác định khóa ứng viên**

Các khóa ứng viên:

- dich_vu_cls_id.

- ma_dich_vu.

Hai thuộc tính này đều xác định duy nhất toàn bộ thông tin dịch vụ.

**c. Chứng minh 1NF**

Mỗi thuộc tính chứa một giá trị đơn. Thông tin mã dịch vụ, tên dịch vụ, loại dịch vụ, đơn giá, trạng thái BHYT và trạng thái hoạt động được lưu thành các cột riêng biệt.

Kết luận: Bảng dich_vu_cls đạt 1NF.

**d. Chứng minh 2NF**

Các khóa ứng viên đều là khóa đơn nên không tồn tại phụ thuộc bộ phận.

Kết luận: Bảng dich_vu_cls đạt 2NF.

**e. Chứng minh 3NF và BCNF**

Hai phụ thuộc hàm đều có vế trái là khóa ứng viên. Không tồn tại phụ thuộc hàm không tầm thường có vế trái không phải siêu khóa.

Kết luận: Bảng dich_vu_cls đạt BCNF, do đó đạt 3NF.

### 3.2.3. Bảng nhà cung cấp (nha_cung_cap)

**Mô tả:**

Bảng nha_cung_cap lưu trữ thông tin các nhà cung cấp dược phẩm, phục vụ nghiệp vụ nhập thuốc và quản lý nguồn cung cấp của bệnh viện.

**a. Tập phụ thuộc hàm**

Ký hiệu:

- A: nha_cung_cap_id.

- B: ma_ncc.

- C: ten_ncc.

- D: so_dien_thoai.

- E: dia_chi.

- F: is_active.

Tập phụ thuộc hàm:

F = {

- A → BCDEF;

- B → ACDEF.  
  }

Trong đó A là khóa chính, B có ràng buộc UNIQUE và NOT NULL.

**b. Xác định khóa ứng viên**

Các khóa ứng viên:

- nha_cung_cap_id.

- ma_ncc.

**c. Chứng minh 1NF**

Các thuộc tính mã nhà cung cấp, tên nhà cung cấp, số điện thoại, địa chỉ và trạng thái hoạt động được lưu trong các cột riêng biệt.

Mỗi thuộc tính chứa một giá trị đơn.

Kết luận: Bảng nha_cung_cap đạt 1NF.

**d. Chứng minh 2NF**

Các khóa ứng viên đều chỉ gồm một thuộc tính nên không tồn tại phụ thuộc bộ phận.

Kết luận: Bảng nha_cung_cap đạt 2NF.

**e. Chứng minh 3NF và BCNF**

Các phụ thuộc hàm đều có vế trái là khóa ứng viên, do đó là siêu khóa.

Kết luận: Bảng nha_cung_cap đạt BCNF, do đó đạt 3NF.

### 3.2.4. Bảng chi tiết đơn thuốc (chi_tiet_don_thuoc)

**Mô tả:**

Bảng chi_tiet_don_thuoc lưu trữ danh sách thuốc được kê trong từng đơn thuốc, bao gồm số lượng, đơn giá, liều dùng, số ngày dùng và cách dùng.

Mỗi thuốc chỉ xuất hiện tối đa một dòng trong cùng một đơn thuốc. Điều này được đảm bảo bằng ràng buộc UNIQUE (don_thuoc_id, thuoc_id).

**a. Cấu trúc bảng**

Ký hiệu các thuộc tính:

| **Ký hiệu** | **Thuộc tính** | **Ràng buộc**         |
|-------------|----------------|-----------------------|
| A           | chi_tiet_dt_id | PRIMARY KEY           |
| B           | don_thuoc_id   | NOT NULL, FOREIGN KEY |
| C           | thuoc_id       | NOT NULL, FOREIGN KEY |
| D           | so_luong       | NOT NULL, CHECK \> 0  |
| E           | don_gia        | NOT NULL, CHECK ≥ 0   |
| F           | lieu_dung      | NOT NULL              |
| G           | so_ngay_dung   | NOT NULL, CHECK \> 0  |
| H           | cach_dung      | NOT NULL              |

Ràng buộc bổ sung: UNIQUE (don_thuoc_id, thuoc_id).

**b. Tập phụ thuộc hàm**

F = {

- A → BCDEFGH;

- BC → ADEFGH.  
  }

Giải thích:

- A → BCDEFGH: Vì A là khóa chính.

- BC → ADEFGH: Vì cặp (don_thuoc_id, thuoc_id) có ràng buộc UNIQUE và cả hai thuộc tính đều NOT NULL.

**c. Xác định khóa ứng viên bằng bao đóng**

Xét A:

A⁺ = {A, B, C, D, E, F, G, H}.

A⁺ chứa toàn bộ thuộc tính của bảng nên A là siêu khóa. A chỉ gồm một thuộc tính nên là khóa ứng viên.

Xét BC:

BC⁺ = {B, C, A, D, E, F, G, H}.

Theo phụ thuộc hàm BC → ADEFGH, bao đóng BC chứa toàn bộ thuộc tính của bảng.

Xét các tập con:

- B⁺ = {B}, không xác định được toàn bộ thuộc tính.

- C⁺ = {C}, không xác định được toàn bộ thuộc tính.

Vì vậy BC là khóa ứng viên tối thiểu.

Các khóa ứng viên:

- A = chi_tiet_dt_id.

- BC = (don_thuoc_id, thuoc_id).

Các thuộc tính khóa: A, B, C.

Các thuộc tính không khóa: D, E, F, G, H.

**d. Chứng minh 1NF**

Mỗi dòng lưu thông tin một loại thuốc trong một đơn thuốc. Các thuộc tính số lượng, đơn giá, liều dùng, số ngày dùng và cách dùng được lưu riêng biệt.

Không gom nhiều loại thuốc vào một ô hoặc lưu danh sách thuốc trong một thuộc tính.

Kết luận: Bảng chi_tiet_don_thuoc đạt 1NF.

**e. Chứng minh 2NF**

Bảng có hai khóa ứng viên là A và BC.

- Đối với khóa A: A chỉ gồm một thuộc tính nên không tồn tại phụ thuộc bộ phận.

- Đối với khóa ghép BC: Cần kiểm tra các thuộc tính không khóa D, E, F, G, H có phụ thuộc vào riêng B hoặc C hay không.

Phân tích theo nghiệp vụ:

- B ↛ D, F, G, H: Một đơn thuốc có thể chứa nhiều loại thuốc khác nhau. Mỗi thuốc có số lượng và hướng dẫn sử dụng riêng.

- B ↛ E: Một đơn thuốc có thể chứa nhiều loại thuốc với đơn giá khác nhau, do đó don_thuoc_id không xác định duy nhất đơn giá của từng dòng chi tiết.

- C ↛ D, F, G, H: Một loại thuốc có thể được kê trong nhiều đơn thuốc khác nhau với số lượng và hướng dẫn sử dụng khác nhau.

Đối với E (don_gia), đây là giá được chụp tại thời điểm kê đơn, không phải giá danh mục hiện tại trong bảng thuoc.

Ví dụ:

| **don_thuoc_id** | **thuoc_id** | **don_gia** |
|------------------|--------------|-------------|
| 101              | 7            | 1500        |
| 102              | 7            | 1800        |

Cùng một loại thuốc có thể được kê trong hai đơn khác nhau với giá khác nhau tại các thời điểm khác nhau.

Vì vậy, thuoc_id không xác định duy nhất don_gia.

Kết luận: Các thuộc tính không khóa phụ thuộc đầy đủ vào khóa ghép BC, không phụ thuộc vào riêng B hoặc C. Bảng chi_tiet_don_thuoc đạt 2NF.

**f. Chứng minh 3NF và BCNF**

Các phụ thuộc hàm không tầm thường:

- A → BCDEFGH.

- BC → ADEFGH.

Cả A và BC đều là khóa ứng viên nên đều là siêu khóa.

Không tồn tại phụ thuộc hàm không tầm thường có vế trái không phải siêu khóa.

Kết luận: Bảng chi_tiet_don_thuoc đạt BCNF, do đó đạt 3NF.

### 3.2.5. Bảng chi tiết phiếu nhập (chi_tiet_phieu_nhap)

**Mô tả:**

Bảng chi_tiet_phieu_nhap lưu thông tin các lô thuốc được nhập trong từng phiếu nhập kho, bao gồm số lượng nhập và giá nhập tại thời điểm giao dịch.

Mỗi lô thuốc chỉ xuất hiện tối đa một lần trong cùng một phiếu nhập theo ràng buộc UNIQUE (phieu_nhap_id, lo_thuoc_id).

**a. Cấu trúc bảng**

Ký hiệu các thuộc tính:

| **Ký hiệu** | **Thuộc tính**         | **Ràng buộc**         |
|-------------|------------------------|-----------------------|
| A           | chi_tiet_phieu_nhap_id | PRIMARY KEY           |
| B           | phieu_nhap_id          | NOT NULL, FOREIGN KEY |
| C           | lo_thuoc_id            | NOT NULL, FOREIGN KEY |
| D           | so_luong_nhap          | NOT NULL, CHECK \> 0  |
| E           | gia_nhap               | NOT NULL, CHECK ≥ 0   |

Ràng buộc bổ sung: UNIQUE (phieu_nhap_id, lo_thuoc_id).

**b. Tập phụ thuộc hàm**

F = {

- A → BCDE;

- BC → ADE.  
  }

Trong đó:

- A xác định toàn bộ thông tin của dòng chi tiết phiếu nhập.

- BC xác định duy nhất số lượng và giá nhập của một lô trong một phiếu nhập.

**c. Xác định khóa ứng viên bằng bao đóng**

Xét A:

A⁺ = {A, B, C, D, E}.

A⁺ chứa toàn bộ thuộc tính nên A là khóa ứng viên.

Xét BC:

BC⁺ = {B, C, A, D, E}.

Theo phụ thuộc hàm BC → ADE, BC xác định toàn bộ thuộc tính.

Xét các tập con:

- B⁺ = {B}.

- C⁺ = {C}.

Các tập con không xác định được toàn bộ thuộc tính. Vì vậy BC là khóa ứng viên tối thiểu.

Các khóa ứng viên:

- A = chi_tiet_phieu_nhap_id.

- BC = (phieu_nhap_id, lo_thuoc_id).

Các thuộc tính khóa: A, B, C.

Các thuộc tính không khóa: D, E.

**d. Chứng minh 1NF**

Mỗi dòng biểu diễn một lô thuốc trong một phiếu nhập cụ thể. Số lượng nhập và giá nhập được lưu thành các giá trị riêng biệt.

Kết luận: Bảng chi_tiet_phieu_nhap đạt 1NF.

**e. Chứng minh 2NF**

Đối với khóa A, do đây là khóa đơn nên không xảy ra phụ thuộc bộ phận.

Đối với khóa ghép BC, xét các thuộc tính không khóa D và E:

- B ↛ D, E: Một phiếu nhập có thể chứa nhiều lô thuốc khác nhau, mỗi lô có số lượng và giá nhập riêng.

- C ↛ D, E: Một lô thuốc có thể được nhập bổ sung trong các phiếu nhập khác nhau với số lượng và giá nhập khác nhau.

Ví dụ:

| **phieu_nhap_id** | **lo_thuoc_id** | **so_luong_nhap** | **gia_nhap** |
|-------------------|-----------------|-------------------|--------------|
| 201               | 301             | 100               | 1200         |
| 202               | 301             | 50                | 1350         |

Cùng một lô thuốc có thể xuất hiện trong nhiều phiếu nhập với giá nhập khác nhau.

Do đó, lo_thuoc_id không xác định duy nhất gia_nhap. Tương tự, phieu_nhap_id không xác định duy nhất số lượng và giá nhập của từng lô.

Kết luận: D và E phụ thuộc đầy đủ vào khóa ghép BC, không phụ thuộc vào riêng B hoặc C. Bảng chi_tiet_phieu_nhap đạt 2NF.

**f. Chứng minh 3NF và BCNF**

Các phụ thuộc hàm không tầm thường:

- A → BCDE.

- BC → ADE.

Cả A và BC đều là khóa ứng viên, do đó đều là siêu khóa.

Không có phụ thuộc hàm không tầm thường nào có vế trái không phải siêu khóa.

Kết luận: Bảng chi_tiet_phieu_nhap đạt BCNF, do đó đạt 3NF.

### 3.2.6. Bảng lịch trực (lich_truc)

**Mô tả:**

Bảng lich_truc quản lý lịch trực của nhân viên trong bệnh viện, bao gồm nhân viên được phân công, khoa phòng, ngày trực, ca trực và phòng khám.

Ràng buộc UNIQUE (nhan_vien_id, ngay_truc, ca_truc) đảm bảo một nhân viên không có hai lịch trực trùng cùng ngày và cùng ca.

**a. Cấu trúc bảng**

Ký hiệu các thuộc tính:

| **Ký hiệu** | **Thuộc tính** | **Ràng buộc**         |
|-------------|----------------|-----------------------|
| A           | lich_truc_id   | PRIMARY KEY           |
| B           | nhan_vien_id   | NOT NULL, FOREIGN KEY |
| C           | khoa_phong_id  | NOT NULL, FOREIGN KEY |
| D           | ngay_truc      | NOT NULL              |
| E           | ca_truc        | NOT NULL              |
| G           | phong_kham     | Có thể NULL           |

Ràng buộc bổ sung: UNIQUE (nhan_vien_id, ngay_truc, ca_truc).

**b. Tập phụ thuộc hàm**

F = {

- A → BCDEG;

- BDE → ACG.  
  }

Trong đó:

- A là khóa chính.

- BDE là khóa ghép được xác định từ ràng buộc UNIQUE và các thuộc tính NOT NULL.

**c. Xác định khóa ứng viên bằng bao đóng**

Xét A:

A⁺ = {A, B, C, D, E, G}.

A⁺ chứa toàn bộ thuộc tính nên A là khóa ứng viên.

Xét BDE:

BDE⁺ = {B, D, E, A, C, G}.

Theo phụ thuộc hàm BDE → ACG, bao đóng BDE chứa toàn bộ thuộc tính.

Xét các tập con:

- BD⁺ = {B, D}.

- BE⁺ = {B, E}.

- DE⁺ = {D, E}.

- B⁺ = {B}.

- D⁺ = {D}.

- E⁺ = {E}.

Các tập con đều không xác định được toàn bộ thuộc tính. Vì vậy BDE là khóa ứng viên tối thiểu.

Các khóa ứng viên:

- A = lich_truc_id.

- BDE = (nhan_vien_id, ngay_truc, ca_truc).

Các thuộc tính khóa: A, B, D, E.

Các thuộc tính không khóa: C, G.

**d. Chứng minh 1NF**

Mỗi dòng lưu một lịch trực cụ thể của một nhân viên. Các thuộc tính ngày trực, ca trực, khoa phòng và phòng khám được lưu thành các cột riêng biệt.

Thuộc tính phong_kham có thể NULL khi chưa bố trí phòng cụ thể.

Kết luận: Bảng lich_truc đạt 1NF.

**e. Chứng minh 2NF**

Đối với khóa A, đây là khóa đơn nên không tồn tại phụ thuộc bộ phận.

Đối với khóa ghép BDE, xét các thuộc tính không khóa C và G.

Phân tích theo nghiệp vụ:

- B ↛ C: Nhân viên có khoa phòng chính nhưng có thể được phân công trực tại khoa khác.

- DE ↛ C, G: Cùng một ngày và ca trực có thể có nhiều nhân viên được phân công tại các khoa và phòng khám khác nhau.

- BDE xác định khoa phòng và phòng khám của một nhân viên trong một ngày và ca trực cụ thể.

Như vậy, không có thuộc tính không khóa nào phụ thuộc vào một phần của khóa ghép BDE.

Kết luận: Bảng lich_truc đạt 2NF.

**f. Chứng minh 3NF và BCNF**

Cần xem xét khả năng tồn tại phụ thuộc hàm:

phong_kham → khoa_phong_id.

Nếu mỗi phòng khám chỉ thuộc cố định một khoa thì phụ thuộc hàm này có thể tồn tại, làm cho vế trái không phải siêu khóa và khoa_phong_id là thuộc tính không khóa. Khi đó bảng sẽ vi phạm 3NF.

Tuy nhiên, thiết kế hiện tại sử dụng thuộc tính phong_kham dưới dạng VARCHAR(50), không có bảng phòng khám riêng và không có ràng buộc thể hiện một phòng khám chỉ thuộc cố định một khoa.

Vì vậy, nhóm sử dụng giả định nghiệp vụ: phòng khám có thể được bố trí cho các khoa khác nhau theo từng ca trực. Ví dụ, một phòng có thể phục vụ khoa Nội vào ca sáng và khoa Nhi vào ca chiều.

Theo giả định này, phong_kham không xác định cố định khoa_phong_id.

Các phụ thuộc hàm còn lại đều có vế trái là A hoặc BDE, cả hai đều là siêu khóa.

Kết luận: Với giả định phòng khám có thể được sử dụng chung giữa các khoa theo ca trực, bảng lich_truc đạt BCNF, do đó đạt 3NF.

Nếu nghiệp vụ thực tế quy định mỗi phòng khám thuộc cố định một khoa, nhóm cần tách thông tin phòng khám thành bảng riêng để tránh phụ thuộc hàm trung gian.

## 3.3. Phân tích các trường hợp dữ liệu dẫn xuất và phi chuẩn hóa

Trong hệ thống quản lý bệnh viện, một số thông tin được lưu trữ nhằm phục vụ việc tra cứu nhanh, thống kê và đáp ứng yêu cầu nghiệp vụ.

Nhóm phân biệt:

- Dư thừa dữ liệu có thể gây vi phạm chuẩn hóa.

- Dữ liệu dẫn xuất được lưu trữ có chủ đích nhằm phục vụ nghiệp vụ và hiệu năng.

### 3.3.1. Bảng hóa đơn (hoa_don)

**Mô tả:**

Bảng hoa_don quản lý thông tin thanh toán viện phí của bệnh nhân trong mỗi ca khám, bao gồm tiền khám, tiền dịch vụ cận lâm sàng, tiền thuốc, phần bảo hiểm y tế chi trả và tổng tiền.

**a. Các thuộc tính liên quan**

| **Thuộc tính** | **Ý nghĩa**               |
|----------------|---------------------------|
| hoa_don_id     | Khóa chính hóa đơn        |
| ma_hoa_don     | Mã hóa đơn duy nhất       |
| ca_kham_id     | Ca khám liên quan         |
| tien_kham      | Tiền khám                 |
| tien_cls       | Tiền dịch vụ cận lâm sàng |
| tien_thuoc     | Tiền thuốc                |
| bhyt_chi_tra   | Số tiền BHYT chi trả      |
| tong_tien      | Tổng tiền hóa đơn         |

**b. Tập phụ thuộc hàm**

Các phụ thuộc hàm từ khóa:

- hoa_don_id → ma_hoa_don, ca_kham_id, thu_ngan_id, tien_kham, tien_cls, tien_thuoc, bhyt_chi_tra, tong_tien, trang_thai, ngay_lap, ngay_thanh_toan, ly_do_huy.

- ma_hoa_don → hoa_don_id, ca_kham_id, thu_ngan_id, tien_kham, tien_cls, tien_thuoc, bhyt_chi_tra, tong_tien, trang_thai, ngay_lap, ngay_thanh_toan, ly_do_huy.

Trong đó:

- hoa_don_id là khóa chính.

- ma_hoa_don là khóa ứng viên bổ sung do có UNIQUE và NOT NULL.

Ngoài ra, bảng có ràng buộc CHECK:

tong_tien = tien_kham + tien_cls + tien_thuoc - bhyt_chi_tra.

Từ ràng buộc này, trong phạm vi dữ liệu hợp lệ, có phụ thuộc hàm:

(tien_kham, tien_cls, tien_thuoc, bhyt_chi_tra) → tong_tien.

**c. Phân tích vi phạm chuẩn hóa**

Vế trái của phụ thuộc hàm trên không phải siêu khóa vì nhiều hóa đơn khác nhau có thể có cùng bốn thành phần tiền.

Trong khi đó, tong_tien là thuộc tính không khóa.

Do đó, bảng hoa_don không đạt 3NF và cũng không đạt BCNF khi xét phụ thuộc hàm này.

**d. Lý do giữ dữ liệu**

Nhóm vẫn giữ thuộc tính tong_tien vì hóa đơn là chứng từ kế toán, cần lưu lại tổng số tiền tại thời điểm lập hóa đơn.

Việc lưu trực tiếp tổng tiền giúp:

- Tra cứu và hiển thị hóa đơn nhanh chóng.

- Thống kê doanh thu thuận tiện.

- Giữ lại giá trị thanh toán tại thời điểm phát sinh giao dịch.

- Hạn chế việc phải tính toán lại các thành phần tiền mỗi khi truy vấn.

Cơ chế đảm bảo tính nhất quán:

- Ràng buộc CHECK kiểm tra tổng tiền phải bằng tổng các thành phần tiền trừ phần BHYT chi trả.

- Các thành phần tiền và tổng tiền phải được cập nhật đồng thời trong cùng giao dịch.

- BR14 được sử dụng để kiểm soát việc chỉnh sửa hóa đơn đã thanh toán bằng trigger BEFORE UPDATE OR DELETE, triển khai ở migration của mốc M3.

Một phương án khác là sử dụng cột sinh tự động GENERATED ALWAYS AS ... STORED trong PostgreSQL để tự động tính tổng tiền. Tuy nhiên, nhóm lựa chọn lưu trực tiếp kết hợp CHECK để phù hợp với nghiệp vụ lưu trữ hóa đơn.

Lưu ý về BR14: DDL hiện tại có chỉ mục UNIQUE có điều kiện trên ca_kham_id để hạn chế mỗi ca khám có nhiều hơn một hóa đơn còn hiệu lực. Chỉ mục này không phải khóa ứng viên vì chỉ áp dụng cho những dòng có trang_thai khác 'DA_HUY'.

Kết luận: Bảng hoa_don không đạt 3NF do lưu thuộc tính tong_tien dẫn xuất. Nhóm chấp nhận sự phi chuẩn hóa này có chủ đích nhằm đáp ứng nghiệp vụ kế toán và sử dụng CHECK để kiểm soát tính nhất quán.

### 3.3.2. Tách bảng lô thuốc (lo_thuoc) và chi tiết phiếu nhập (chi_tiet_phieu_nhap)

**Mô tả:**

Trong thiết kế quản lý kho, thông tin nhận dạng lô thuốc và thông tin giao dịch nhập kho là hai loại dữ liệu khác nhau.

Nếu gộp thông tin lô thuốc và thông tin nhập kho vào một quan hệ, dữ liệu nhận dạng lô thuốc có thể bị lặp lại khi lô thuốc xuất hiện trong nhiều phiếu nhập.

Nhóm thực hiện tách thành hai bảng lo_thuoc và chi_tiet_phieu_nhap nhằm hạn chế dư thừa và loại bỏ phụ thuộc bộ phận.

**a. Quan hệ trước khi tách**

Quan hệ ban đầu được mô hình hóa:

NhapLo(phieu_nhap_id, lo_thuoc_id, thuoc_id, so_lo, ngay_san_xuat, han_su_dung, so_luong_nhap, gia_nhap).

Trong đó:

- phieu_nhap_id: Mã phiếu nhập.

- lo_thuoc_id: Mã lô thuốc.

- thuoc_id: Mã thuốc.

- so_lo: Số lô thuốc.

- ngay_san_xuat: Ngày sản xuất.

- han_su_dung: Hạn sử dụng.

- so_luong_nhap: Số lượng nhập trong lần giao dịch.

- gia_nhap: Giá nhập trong lần giao dịch.

**b. Phân tích phụ thuộc hàm**

Tập phụ thuộc hàm:

F = {

- lo_thuoc_id → thuoc_id, so_lo, ngay_san_xuat, han_su_dung;

- (thuoc_id, so_lo) → lo_thuoc_id;

- (phieu_nhap_id, lo_thuoc_id) → so_luong_nhap, gia_nhap.  
  }

Khóa ứng viên của quan hệ ban đầu:

- (phieu_nhap_id, lo_thuoc_id).

- (phieu_nhap_id, thuoc_id, so_lo).

Trong đó, khóa thứ hai được suy ra từ phụ thuộc hàm (thuoc_id, so_lo) → lo_thuoc_id. Khi kết hợp với phieu_nhap_id, tập thuộc tính (phieu_nhap_id, thuoc_id, so_lo) xác định toàn bộ các thuộc tính của quan hệ ban đầu và là khóa ứng viên tối thiểu.

**c. Phân tích vi phạm 2NF**

Xét phụ thuộc:

lo_thuoc_id → thuoc_id, so_lo, ngay_san_xuat, han_su_dung.

Khóa của quan hệ ban đầu là khóa ghép (phieu_nhap_id, lo_thuoc_id).

Trong đó, lo_thuoc_id chỉ là một phần của khóa ghép nhưng lại xác định các thông tin nhận dạng lô thuốc.

Như vậy, các thuộc tính thuoc_id, so_lo, ngay_san_xuat và han_su_dung phụ thuộc vào một phần khóa, không phụ thuộc đầy đủ vào toàn bộ khóa ghép.

Đây là phụ thuộc bộ phận, làm quan hệ ban đầu vi phạm 2NF.

Các bất thường có thể xảy ra:

- Bất thường cập nhật: Thông tin ngày sản xuất và hạn sử dụng của cùng một lô phải được cập nhật ở nhiều dòng nếu lô xuất hiện trong nhiều phiếu nhập.

- Bất thường thêm: Khó tạo thông tin một lô thuốc độc lập nếu chưa có phiếu nhập tương ứng.

- Bất thường xóa: Nếu xóa giao dịch nhập duy nhất của một lô, thông tin nhận dạng lô thuốc có thể bị mất theo.

**d. Tách bảng theo định lý Heath**

Định lý Heath: Cho quan hệ R(X, Y, Z), nếu X → Y thì phép tách R thành R1(X, Y) và R2(X, Z) là phép tách không mất mát thông tin, tức R = R1 ⋈ R2, trong đó ⋈ là phép nối tự nhiên theo các thuộc tính chung.

Áp dụng:

- X = lo_thuoc_id.

- Y = {thuoc_id, so_lo, ngay_san_xuat, han_su_dung}.

- Z = {phieu_nhap_id, so_luong_nhap, gia_nhap}.

Sau khi tách thu được hai bảng:

**Bảng 1: lo_thuoc**

lo_thuoc(lo_thuoc_id, thuoc_id, so_lo, ngay_san_xuat, han_su_dung, so_luong_ton).

Bảng lưu thông tin nhận dạng và đặc điểm của từng lô thuốc.

**Bảng 2: chi_tiet_phieu_nhap**

chi_tiet_phieu_nhap(chi_tiet_phieu_nhap_id, phieu_nhap_id, lo_thuoc_id, so_luong_nhap, gia_nhap).

Bảng lưu thông tin số lượng và giá nhập của từng lô trong từng phiếu nhập.

Cột so_luong_ton (mục f) và khóa thay thế chi_tiet_phieu_nhap_id được nhóm bổ sung sau khi tách, không làm thay đổi kết quả phân tích.

**e. Kiểm tra kết quả sau khi tách**

**Tính không mất mát thông tin:**

Hai bảng có thuộc tính chung là lo_thuoc_id. Trong bảng lo_thuoc, lo_thuoc_id là khóa chính nên xác định duy nhất thông tin lô thuốc.

Khi kết nối hai bảng theo lo_thuoc_id, có thể khôi phục thông tin của quan hệ nhập lô ban đầu.

Vì vậy, phép tách là phép tách không mất mát thông tin theo phụ thuộc hàm đã xác định.

**Bảo toàn phụ thuộc hàm:**

- Các phụ thuộc liên quan đến thông tin lô thuốc được lưu trong bảng lo_thuoc.

- Phụ thuộc (phieu_nhap_id, lo_thuoc_id) → so_luong_nhap, gia_nhap được lưu trong bảng chi_tiet_phieu_nhap.

Các phụ thuộc hàm chính được bảo toàn sau khi tách.

**Đánh giá BCNF:**

- Bảng lo_thuoc có khóa chính lo_thuoc_id và khóa UNIQUE (thuoc_id, so_lo).

- Bảng chi_tiet_phieu_nhap có khóa chính chi_tiet_phieu_nhap_id và khóa UNIQUE (phieu_nhap_id, lo_thuoc_id).

Các phụ thuộc hàm được phân tích đều có vế trái là khóa ứng viên.

Kết luận: Hai bảng sau khi tách đạt BCNF theo các phụ thuộc hàm đã xác định.

**f. Phân tích thuộc tính so_luong_ton**

Bảng lo_thuoc vẫn lưu thuộc tính so_luong_ton nhằm phục vụ kiểm tra và quản lý tồn kho.

Về nghiệp vụ, số lượng tồn có thể tính từ tổng số lượng nhập trừ tổng số lượng xuất của từng lô:

so_luong_ton = Tổng số lượng nhập - Tổng số lượng xuất.

Trong đó:

- Số lượng nhập được lấy từ chi_tiet_phieu_nhap.

- Số lượng xuất được lấy từ chi_tiet_xuat_lo.

Xét trong phạm vi bảng lo_thuoc, so_luong_ton phụ thuộc vào khóa lo_thuoc_id.

Tuy nhiên, đây là dữ liệu dẫn xuất có thể tính toán từ các bảng giao dịch nhập và xuất kho. Vì vậy, việc lưu trữ đồng thời tạo ra sự dư thừa dữ liệu giữa các bảng.

Lý do giữ:

- BR03 cần kiểm tra tồn kho nhanh khi kê đơn và xuất thuốc.

- Việc tính lại toàn bộ lịch sử nhập và xuất mỗi lần kiểm tra có thể làm tăng thời gian truy vấn.

- Lưu số lượng tồn giúp hệ thống kiểm tra tồn kho thuận tiện hơn.

Cơ chế đảm bảo tính nhất quán dự kiến:

- CHECK (so_luong_ton \>= 0) ngăn số lượng tồn âm.

- Cập nhật tồn kho trong cùng giao dịch với thao tác xuất thuốc.

- Sử dụng SELECT ... FOR UPDATE khi xử lý giao dịch xuất kho theo BR11.

- Thực hiện truy vấn đối soát giữa số lượng tồn lưu trữ và tổng nhập trừ tổng xuất.

Kết luận: Việc tách lo_thuoc và chi_tiet_phieu_nhap giúp loại bỏ phụ thuộc bộ phận trong thiết kế nhập kho ban đầu. Thuộc tính so_luong_ton được giữ lại có chủ đích nhằm tối ưu hiệu năng và cần được kiểm soát bằng giao dịch, khóa dòng và cơ chế đối soát.

### 3.3.3. Các trường hợp dư thừa dữ liệu có chủ đích khác

Ngoài các trường hợp đã phân tích, hệ thống còn một số thuộc tính được lưu trữ nhằm đáp ứng yêu cầu nghiệp vụ.

| **Thuộc tính được lưu**                        | **Dữ liệu có liên quan**                                                | **Lý do giữ**                                                                                         | **Cơ chế kiểm soát**                                                                  |
|------------------------------------------------|-------------------------------------------------------------------------|-------------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------------|
| chi_tiet_don_thuoc.don_gia                     | thuoc.gia_ban                                                           | Lưu giá thuốc tại thời điểm kê đơn, không làm thay đổi giá của đơn thuốc cũ khi giá danh mục thay đổi | Sao chép giá tại thời điểm tạo chi tiết đơn thuốc                                     |
| chi_tiet_chi_dinh.don_gia                      | dich_vu_cls.don_gia                                                     | Lưu giá dịch vụ tại thời điểm chỉ định                                                                | Sao chép giá tại thời điểm tạo chỉ định                                               |
| hoa_don.tien_kham                              | ca_kham.tien_kham                                                       | Cố định tiền khám tại thời điểm lập hóa đơn                                                           | CHECK tổng tiền và kiểm soát cập nhật hóa đơn                                         |
| hoa_don.tien_cls                               | Tổng tiền dịch vụ cận lâm sàng                                          | Cố định tiền dịch vụ tại thời điểm lập hóa đơn                                                        | Tính toán khi lập hóa đơn và kiểm soát giao dịch                                      |
| hoa_don.tien_thuoc                             | Tổng tiền thuốc trong đơn                                               | Cố định tiền thuốc tại thời điểm lập hóa đơn                                                          | Tính toán khi lập hóa đơn và kiểm soát giao dịch                                      |
| ca_kham.benh_nhan_id, bac_si_id, khoa_phong_id | Các thuộc tính cùng tên trong lich_hen khi ca khám được tạo từ lịch hẹn | Ca khám vẫn cần lưu đầy đủ thông tin ngay cả khi không có lịch hẹn                                    | Cần trigger hoặc kiểm tra nghiệp vụ để đảm bảo dữ liệu khớp khi lich_hen_id khác NULL |
| lo_thuoc.so_luong_ton                          | Tổng nhập trừ tổng xuất theo lô                                         | Kiểm tra tồn kho nhanh                                                                                | CHECK, giao dịch và khóa dòng                                                         |

**Phân tích thuộc tính data_changes trong bảng audit_log**

Bảng audit_log sử dụng thuộc tính data_changes kiểu JSONB để lưu nội dung thay đổi của các thao tác INSERT, UPDATE và DELETE.

JSONB có thể chứa nhiều cặp khóa – giá trị bên trong. Nếu xét nghiêm ngặt về tính nguyên tố trong mô hình quan hệ, các thành phần bên trong JSONB có thể được xem là dữ liệu có cấu trúc lồng nhau.

Tuy nhiên, nhóm lựa chọn sử dụng data_changes như một đối tượng nhật ký hoàn chỉnh, đại diện cho ảnh chụp thông tin trước và sau khi thay đổi.

Lý do giữ:

- Có thể lưu nội dung thay đổi của nhiều loại bảng khác nhau.

- Không cần tạo thêm nhiều bảng riêng cho từng loại dữ liệu nhật ký.

- Phù hợp với yêu cầu kiểm toán và truy xuất lịch sử thao tác theo BR06.

Cách kiểm soát:

- Lưu nội dung thay đổi thành một đối tượng JSONB hoàn chỉnh.

- Không sử dụng các thành phần bên trong data_changes làm nguồn dữ liệu nghiệp vụ chính.

- Hạn chế cập nhật riêng lẻ từng thành phần trong đối tượng nhật ký.

Kết luận: Nhóm chấp nhận JSONB như một ngoại lệ có chủ đích phục vụ nghiệp vụ kiểm toán. Nếu xét 1NF theo quan điểm dữ liệu lồng nhau không nguyên tố thì bảng audit_log cần được ghi nhận là trường hợp ngoại lệ, không nên khẳng định đạt 1NF một cách tuyệt đối mà không nêu rõ giả định.

## 3.4. Tổng hợp và đánh giá toàn bộ cơ sở dữ liệu

### 3.4.1. Phân nhóm chức năng

Cơ sở dữ liệu gồm 21 bảng, được chia thành các nhóm chức năng:

**Nhóm quản lý tổ chức và người dùng:**

- khoa_phong

- vai_tro

- nhan_vien

- tai_khoan

Nhóm này quản lý cơ cấu khoa phòng, thông tin nhân viên và tài khoản đăng nhập. Bảng tai_khoan tham chiếu đến nhan_vien và vai_tro để quản lý quyền truy cập.

**Nhóm quản lý bệnh nhân và khám bệnh:**

- benh_nhan

- the_bhyt

- lich_truc

- lich_hen

- ca_kham

Nhóm này quản lý hồ sơ bệnh nhân, thẻ bảo hiểm y tế, lịch trực, lịch hẹn và các ca khám ngoại trú.

**Nhóm dịch vụ và điều trị:**

- dich_vu_cls

- chi_tiet_chi_dinh

- don_thuoc

- chi_tiet_don_thuoc

Nhóm này quản lý danh mục dịch vụ cận lâm sàng, chỉ định dịch vụ và đơn thuốc được kê cho bệnh nhân.

**Nhóm quản lý dược và kho:**

- nha_cung_cap

- thuoc

- phieu_nhap_kho

- lo_thuoc

- chi_tiet_phieu_nhap

- chi_tiet_xuat_lo

Nhóm này quản lý nhà cung cấp, danh mục thuốc, phiếu nhập kho, lô thuốc và các giao dịch nhập xuất theo từng lô.

**Nhóm thanh toán và kiểm toán:**

- hoa_don

- audit_log

Nhóm này quản lý hóa đơn viện phí và lịch sử thao tác dữ liệu trong hệ thống.

### 3.4.2. Bảng tổng hợp khóa ứng viên và đánh giá chuẩn hóa

| **STT** | **Tên bảng**        | **Khóa chính**         | **Khóa ứng viên khác**             | **3NF** | **BCNF** | **Ghi chú**                                        |
|---------|---------------------|------------------------|------------------------------------|---------|----------|----------------------------------------------------|
| 1       | khoa_phong          | khoa_phong_id          | ma_khoa                            | Đạt     | Đạt      | parent_id tự tham chiếu                            |
| 2       | vai_tro             | vai_tro_id             | ma_vai_tro, db_role_name           | Đạt     | Đạt      | Chứng minh tại 3.2.1                               |
| 3       | nhan_vien           | nhan_vien_id           | ma_nhan_vien                       | Đạt     | Đạt      | Mã nhân viên UNIQUE NOT NULL                       |
| 4       | tai_khoan           | tai_khoan_id           | nhan_vien_id, ten_dang_nhap        | Đạt     | Đạt      | Quan hệ 1–1 với nhan_vien                          |
| 5       | benh_nhan           | benh_nhan_id           | ma_benh_nhan                       | Đạt     | Đạt      | cccd UNIQUE nhưng nullable                         |
| 6       | the_bhyt            | the_bhyt_id            | ma_bhyt                            | Đạt     | Đạt      | Mã BHYT UNIQUE NOT NULL                            |
| 7       | lich_truc           | lich_truc_id           | (nhan_vien_id, ngay_truc, ca_truc) | Đạt\*   | Đạt\*    | Khóa ghép được chứng minh tại 3.2.6                |
| 8       | lich_hen            | lich_hen_id            | Không có                           | Đạt     | Đạt      | BR01 là UNIQUE INDEX có điều kiện                  |
| 9       | ca_kham             | ca_kham_id             | ma_ca_kham                         | Đạt     | Đạt      | lich_hen_id UNIQUE nhưng nullable                  |
| 10      | dich_vu_cls         | dich_vu_cls_id         | ma_dich_vu                         | Đạt     | Đạt      | Chứng minh tại 3.2.2                               |
| 11      | chi_tiet_chi_dinh   | chi_tiet_cd_id         | (ca_kham_id, dich_vu_cls_id)       | Đạt     | Đạt      | Khóa ghép có UNIQUE                                |
| 12      | nha_cung_cap        | nha_cung_cap_id        | ma_ncc                             | Đạt     | Đạt      | Chứng minh tại 3.2.3                               |
| 13      | thuoc               | thuoc_id               | ma_thuoc                           | Đạt     | Đạt      | Mã thuốc UNIQUE NOT NULL                           |
| 14      | phieu_nhap_kho      | phieu_nhap_id          | ma_phieu_nhap                      | Đạt     | Đạt      | Mã phiếu nhập UNIQUE NOT NULL                      |
| 15      | lo_thuoc            | lo_thuoc_id            | (thuoc_id, so_lo)                  | Đạt     | Đạt      | so_luong_ton là dữ liệu dẫn xuất                   |
| 16      | don_thuoc           | don_thuoc_id           | ma_don_thuoc                       | Đạt     | Đạt      | Mã đơn thuốc UNIQUE NOT NULL                       |
| 17      | chi_tiet_don_thuoc  | chi_tiet_dt_id         | (don_thuoc_id, thuoc_id)           | Đạt     | Đạt      | Chứng minh tại 3.2.4                               |
| 18      | chi_tiet_xuat_lo    | chi_tiet_xl_id         | (chi_tiet_dt_id, lo_thuoc_id)      | Đạt     | Đạt      | Khóa ghép có UNIQUE                                |
| 19      | hoa_don             | hoa_don_id             | ma_hoa_don                         | Không   | Không    | tong_tien dẫn xuất, xem 3.3.1                      |
| 20      | audit_log           | audit_log_id           | Không có                           | Đạt\*   | Đạt\*    | JSONB được xem là một đối tượng nhật ký hoàn chỉnh |
| 21      | chi_tiet_phieu_nhap | chi_tiet_phieu_nhap_id | (phieu_nhap_id, lo_thuoc_id)       | Đạt     | Đạt      | Chứng minh tại 3.2.5                               |

**Ghi chú:**

1.  Các khóa ứng viên bổ sung được xác định dựa trên ràng buộc UNIQUE kết hợp NOT NULL trong DDL.

2.  Thuộc tính cccd của bảng benh_nhan có UNIQUE nhưng cho phép NULL nên không được xem là khóa ứng viên theo định nghĩa khóa chặt chẽ.

3.  lich_hen có chỉ mục UNIQUE có điều kiện BR01. Chỉ mục chỉ áp dụng cho lịch chưa bị hủy nên không phải khóa ứng viên của toàn bộ bảng.

4.  ca_kham có lich_hen_id UNIQUE nhưng cho phép NULL nên không được xem là khóa ứng viên bổ sung theo định nghĩa khóa chặt chẽ.

5.  hoa_don có chỉ mục UNIQUE có điều kiện theo ca_kham_id trong BR14. Chỉ mục này không phải khóa ứng viên của toàn bộ bảng.

6.  Đánh giá lich_truc dựa trên giả định phòng khám có thể được sử dụng chung giữa các khoa theo ca trực.

7.  Đánh giá audit_log theo giả định data_changes được xem như một đối tượng JSONB hoàn chỉnh trong phạm vi nghiệp vụ. Nếu yêu cầu 1NF nghiêm ngặt đối với dữ liệu lồng nhau, cần ghi nhận đây là ngoại lệ có chủ đích.

Theo phạm vi phụ thuộc hàm đã phân tích, 20/21 bảng được đánh giá đạt BCNF theo các giả định nghiệp vụ nêu trên; riêng hoa_don không đạt 3NF do thuộc tính tong_tien được xác định từ các thành phần tiền.

## 3.5. Kết luận

Qua quá trình thiết kế và phân tích cơ sở dữ liệu, nhóm đã rà soát 21 bảng trong hệ thống quản lý bệnh viện, xác định các khóa chính, khóa ứng viên và các phụ thuộc hàm quan trọng.

Nhóm đã chứng minh chi tiết các bảng vai_tro, dich_vu_cls, nha_cung_cap và ba bảng có khóa ghép gồm chi_tiet_don_thuoc, chi_tiet_phieu_nhap và lich_truc.

Việc xác định khóa ứng viên được thực hiện bằng phương pháp bao đóng. Quá trình đánh giá 2NF sử dụng phân tích phụ thuộc bộ phận và ví dụ nghiệp vụ để làm rõ sự phụ thuộc đầy đủ của các thuộc tính không khóa vào khóa ghép.

Trong quá trình rà soát thiết kế kho thuốc, nhóm đã xác định phụ thuộc bộ phận trong quan hệ nhập lô ban đầu. Nhóm thực hiện tách quan hệ thành lo_thuoc và chi_tiet_phieu_nhap theo định lý Heath, đảm bảo phép tách không mất mát thông tin và bảo toàn các phụ thuộc hàm chính.

Kết quả đánh giá cho thấy 20/21 bảng đạt BCNF theo các giả định nghiệp vụ đã nêu. Riêng bảng hoa_don không đạt 3NF do lưu trữ thuộc tính tong_tien dẫn xuất từ các thành phần tiền. Nhóm chấp nhận sự phi chuẩn hóa này có chủ đích để đáp ứng yêu cầu lưu trữ chứng từ và thống kê thanh toán, đồng thời sử dụng CHECK để đảm bảo công thức tính tổng tiền.

Ngoài ra, nhóm đã phân tích các trường hợp lưu trữ dữ liệu dẫn xuất như so_luong_ton, giá thuốc tại thời điểm kê đơn, giá dịch vụ tại thời điểm chỉ định và dữ liệu JSONB trong audit_log. Các trường hợp này được xem xét theo mục đích nghiệp vụ, hiệu năng và yêu cầu kiểm soát tính nhất quán.

Nhìn chung, việc áp dụng các nguyên tắc chuẩn hóa giúp cơ sở dữ liệu hạn chế dư thừa, giảm các bất thường khi thêm, sửa, xóa dữ liệu và đảm bảo tính toàn vẹn giữa các bảng. Đây là nền tảng quan trọng để phát triển hệ thống quản lý bệnh viện sử dụng Java Spring Boot và PostgreSQL.
