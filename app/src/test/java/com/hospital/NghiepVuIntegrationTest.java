package com.hospital;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.List;

import com.hospital.dto.BatDauKhamRequest;
import com.hospital.dto.ChiDinhClsRequest;
import com.hospital.dto.DatLichRequest;
import com.hospital.dto.KeDonRequest;
import com.hospital.dto.KetThucKhamRequest;
import com.hospital.dto.LapHoaDonRequest;
import com.hospital.dto.LoginRequest;
import com.hospital.dto.ThuocKeItem;
import com.hospital.entity.BenhNhan;
import com.hospital.entity.DichVuCls;
import com.hospital.entity.KhoaPhong;
import com.hospital.entity.LoThuoc;
import com.hospital.entity.NhanVien;
import com.hospital.entity.TaiKhoan;
import com.hospital.entity.TheBhyt;
import com.hospital.entity.Thuoc;
import com.hospital.entity.VaiTro;
import com.hospital.repository.BenhNhanRepository;
import com.hospital.repository.DichVuClsRepository;
import com.hospital.repository.KhoaPhongRepository;
import com.hospital.repository.LoThuocRepository;
import com.hospital.repository.NhanVienRepository;
import com.hospital.repository.TaiKhoanRepository;
import com.hospital.repository.TheBhytRepository;
import com.hospital.repository.ThuocRepository;
import com.hospital.repository.VaiTroRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.core.io.ClassPathResource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.startsWith;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@AutoConfigureMockMvc
class NghiepVuIntegrationTest extends AbstractIntegrationTest {

	@Autowired
	private MockMvc mockMvc;

	@Autowired
	private ObjectMapper objectMapper;

	@Autowired
	private JdbcTemplate jdbcTemplate;

	@Autowired
	private PasswordEncoder passwordEncoder;

	@Autowired
	private KhoaPhongRepository khoaPhongRepository;

	@Autowired
	private VaiTroRepository vaiTroRepository;

	@Autowired
	private NhanVienRepository nhanVienRepository;

	@Autowired
	private TaiKhoanRepository taiKhoanRepository;

	@Autowired
	private BenhNhanRepository benhNhanRepository;

	@Autowired
	private TheBhytRepository theBhytRepository;

	@Autowired
	private DichVuClsRepository dichVuClsRepository;

	@Autowired
	private ThuocRepository thuocRepository;

	@Autowired
	private LoThuocRepository loThuocRepository;

	private Long khoaNoiId;
	private Long bacSiId;
	private Long benhNhan1Id;
	private Long benhNhan2Id;
	private Long dichVuClsBhytId;
	private Long thuocBhytId;
	private Long loHetHanSomId;
	private Long loHetHanMuonId;

	@BeforeEach
	void setUpFixtures() throws Exception {
		ensureDatabaseProceduresExist();
		ensureDatabaseRolesAndGrants();

		KhoaPhong khoaNoi = khoaPhongRepository.findByMaKhoa("K_NOI_NV_TEST").orElseGet(() -> {
			KhoaPhong k = new KhoaPhong();
			k.setMaKhoa("K_NOI_NV_TEST");
			k.setTenKhoa("Khoa Nội Nghiệp Vụ");
			k.setLoaiKhoa("KHOA_LAM_SANG");
			return khoaPhongRepository.save(k);
		});
		khoaNoiId = khoaNoi.getKhoaPhongId();

		VaiTro vtHanhChinh = vaiTroRepository.findByMaVaiTro("HANH_CHINH").orElseGet(() -> {
			VaiTro vt = new VaiTro();
			vt.setMaVaiTro("HANH_CHINH");
			vt.setTenVaiTro("Nhân viên hành chính");
			vt.setDbRoleName("role_receptionist");
			return vaiTroRepository.save(vt);
		});

		VaiTro vtBacSi = vaiTroRepository.findByMaVaiTro("BAC_SI").orElseGet(() -> {
			VaiTro vt = new VaiTro();
			vt.setMaVaiTro("BAC_SI");
			vt.setTenVaiTro("Bác sĩ");
			vt.setDbRoleName("role_doctor");
			return vaiTroRepository.save(vt);
		});

		VaiTro vtDuocSi = vaiTroRepository.findByMaVaiTro("DUOC_SI").orElseGet(() -> {
			VaiTro vt = new VaiTro();
			vt.setMaVaiTro("DUOC_SI");
			vt.setTenVaiTro("Dược sĩ");
			vt.setDbRoleName("role_pharmacist");
			return vaiTroRepository.save(vt);
		});

		NhanVien nvHanhChinh = nhanVienRepository.findByMaNhanVien("HC_NV_01").orElseGet(() -> {
			NhanVien nv = new NhanVien();
			nv.setMaNhanVien("HC_NV_01");
			nv.setHoTen("Lê Thị Hành Chính");
			nv.setChucDanh("Nhân viên tiếp đón");
			nv.setKhoaPhong(khoaNoi);
			return nhanVienRepository.save(nv);
		});
		taiKhoanRepository.findByTenDangNhapWithDetails("hc.nghiepvu").orElseGet(() -> {
			TaiKhoan tk = new TaiKhoan();
			tk.setNhanVien(nvHanhChinh);
			tk.setVaiTro(vtHanhChinh);
			tk.setTenDangNhap("hc.nghiepvu");
			tk.setMatKhauHash(passwordEncoder.encode("MatKhau@123"));
			tk.setIsActive(Boolean.TRUE);
			return taiKhoanRepository.save(tk);
		});

		NhanVien nvBacSi = nhanVienRepository.findByMaNhanVien("BS_NV_01").orElseGet(() -> {
			NhanVien nv = new NhanVien();
			nv.setMaNhanVien("BS_NV_01");
			nv.setHoTen("BS. Phạm Văn Khám");
			nv.setChucDanh("Bác sĩ điều trị");
			nv.setKhoaPhong(khoaNoi);
			return nhanVienRepository.save(nv);
		});
		bacSiId = nvBacSi.getNhanVienId();
		taiKhoanRepository.findByTenDangNhapWithDetails("bs.nghiepvu").orElseGet(() -> {
			TaiKhoan tk = new TaiKhoan();
			tk.setNhanVien(nvBacSi);
			tk.setVaiTro(vtBacSi);
			tk.setTenDangNhap("bs.nghiepvu");
			tk.setMatKhauHash(passwordEncoder.encode("MatKhau@123"));
			tk.setIsActive(Boolean.TRUE);
			return taiKhoanRepository.save(tk);
		});

		NhanVien nvDuocSi = nhanVienRepository.findByMaNhanVien("DS_NV_01").orElseGet(() -> {
			NhanVien nv = new NhanVien();
			nv.setMaNhanVien("DS_NV_01");
			nv.setHoTen("DS. Nguyễn Thị Dược");
			nv.setChucDanh("Dược sĩ phát thuốc");
			nv.setKhoaPhong(khoaNoi);
			return nhanVienRepository.save(nv);
		});
		taiKhoanRepository.findByTenDangNhapWithDetails("ds.nghiepvu").orElseGet(() -> {
			TaiKhoan tk = new TaiKhoan();
			tk.setNhanVien(nvDuocSi);
			tk.setVaiTro(vtDuocSi);
			tk.setTenDangNhap("ds.nghiepvu");
			tk.setMatKhauHash(passwordEncoder.encode("MatKhau@123"));
			tk.setIsActive(Boolean.TRUE);
			return taiKhoanRepository.save(tk);
		});

		BenhNhan bn1 = benhNhanRepository.findByMaBenhNhan("BN_NV_01").orElseGet(() -> {
			BenhNhan bn = new BenhNhan();
			bn.setMaBenhNhan("BN_NV_01");
			bn.setHoTen("Nguyễn Văn BHYT");
			bn.setNgaySinh(LocalDate.of(1990, 3, 20));
			bn.setGioiTinh("NAM");
			return benhNhanRepository.save(bn);
		});
		benhNhan1Id = bn1.getBenhNhanId();

		theBhytRepository.findByMaBhyt("DN4010000000001").orElseGet(() -> {
			TheBhyt the = new TheBhyt();
			the.setBenhNhan(bn1);
			the.setMaBhyt("DN4010000000001");
			the.setMucHuong(new BigDecimal("80.00"));
			the.setTuNgay(LocalDate.now().minusMonths(6));
			the.setDenNgay(LocalDate.now().plusMonths(6));
			the.setIsActive(Boolean.TRUE);
			return theBhytRepository.save(the);
		});

		BenhNhan bn2 = benhNhanRepository.findByMaBenhNhan("BN_NV_02").orElseGet(() -> {
			BenhNhan bn = new BenhNhan();
			bn.setMaBenhNhan("BN_NV_02");
			bn.setHoTen("Trần Thị Đặt Trùng");
			bn.setNgaySinh(LocalDate.of(1995, 8, 12));
			bn.setGioiTinh("NU");
			return benhNhanRepository.save(bn);
		});
		benhNhan2Id = bn2.getBenhNhanId();

		DichVuCls dvCls = dichVuClsRepository.findByMaDichVu("CLS_NV_BHYT_01").orElseGet(() -> {
			DichVuCls dv = new DichVuCls();
			dv.setMaDichVu("CLS_NV_BHYT_01");
			dv.setTenDichVu("Xét nghiệm công thức máu");
			dv.setLoaiDichVu("XET_NGHIEM");
			dv.setDonGia(new BigDecimal("100000.00"));
			dv.setThuocBhyt(Boolean.TRUE);
			dv.setIsActive(Boolean.TRUE);
			return dichVuClsRepository.save(dv);
		});
		dichVuClsBhytId = dvCls.getDichVuClsId();

		Thuoc thuoc = thuocRepository.findByMaThuoc("T_NV_FEFO_01").orElseGet(() -> {
			Thuoc t = new Thuoc();
			t.setMaThuoc("T_NV_FEFO_01");
			t.setTenThuoc("Amoxicillin 500mg FEFO Test");
			t.setHoatChat("Amoxicillin");
			t.setDonViTinh("Viên");
			t.setGiaBan(new BigDecimal("50000.00"));
			t.setNguongCanhBao(5);
			t.setThuocBhyt(Boolean.TRUE);
			return thuocRepository.save(t);
		});
		thuocBhytId = thuoc.getThuocId();

		List<LoThuoc> existingLots = loThuocRepository.findByThuocThuocIdOrderByHanSuDungAsc(thuocBhytId);
		if (existingLots.isEmpty()) {
			LoThuoc loSom = new LoThuoc();
			loSom.setThuoc(thuoc);
			loSom.setSoLo("LO-FEFO-SOM");
			loSom.setNgaySanXuat(LocalDate.now().minusMonths(6));
			loSom.setHanSuDung(LocalDate.now().plusDays(30));
			loSom.setSoLuongTon(10);
			loSom = loThuocRepository.save(loSom);
			loHetHanSomId = loSom.getLoThuocId();

			LoThuoc loMuon = new LoThuoc();
			loMuon.setThuoc(thuoc);
			loMuon.setSoLo("LO-FEFO-MUON");
			loMuon.setNgaySanXuat(LocalDate.now().minusMonths(1));
			loMuon.setHanSuDung(LocalDate.now().plusYears(1));
			loMuon.setSoLuongTon(50);
			loMuon = loThuocRepository.save(loMuon);
			loHetHanMuonId = loMuon.getLoThuocId();
		} else {
			loHetHanSomId = existingLots.get(0).getLoThuocId();
			loHetHanMuonId = existingLots.get(1).getLoThuocId();
		}
	}

	@Test
	void shouldRejectDuplicateAppointmentWithHttp409() throws Exception {
		String receptionistToken = loginAndGetToken("hc.nghiepvu", "MatKhau@123");
		LocalDate targetDate = LocalDate.now().plusDays(7);

		DatLichRequest first = new DatLichRequest(
				benhNhan1Id, bacSiId, khoaNoiId, targetDate, "SANG", 1, new BigDecimal("150000.00"), Boolean.FALSE
		);
		mockMvc.perform(post("/api/lich-hen")
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + receptionistToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(first)))
				.andExpect(status().isCreated())
				.andExpect(jsonPath("$.success").value(true))
				.andExpect(jsonPath("$.data.trangThai").value("CHO_KHAM"));

		// Đặt trùng (bacSiId, ngayKham, caKham, soThuTu) -> vi phạm BR01 -> HTTP 409
		DatLichRequest duplicate = new DatLichRequest(
				benhNhan2Id, bacSiId, khoaNoiId, targetDate, "SANG", 1, new BigDecimal("150000.00"), Boolean.FALSE
		);
		mockMvc.perform(post("/api/lich-hen")
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + receptionistToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(duplicate)))
				.andExpect(status().isConflict())
				.andExpect(jsonPath("$.success").value(false))
				.andExpect(jsonPath("$.message", startsWith("BR01:")));
	}

	@Test
	void shouldExecuteFullClinicalFlowFefoAndCalculateInvoiceViaSpLapHoaDon() throws Exception {
		String receptionistToken = loginAndGetToken("hc.nghiepvu", "MatKhau@123");
		String doctorToken = loginAndGetToken("bs.nghiepvu", "MatKhau@123");
		String pharmacistToken = loginAndGetToken("ds.nghiepvu", "MatKhau@123");

		// 1. Hành chính đặt lịch hẹn + tạo ca khám CHO_KHAM (tienKham = 150000)
		DatLichRequest datLichReq = new DatLichRequest(
				benhNhan1Id, bacSiId, khoaNoiId, LocalDate.now().plusDays(10), "CHIEU", 1,
				new BigDecimal("150000.00"), Boolean.TRUE
		);
		MvcResult lichRes = mockMvc.perform(post("/api/lich-hen")
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + receptionistToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(datLichReq)))
				.andExpect(status().isCreated())
				.andExpect(jsonPath("$.data.caKhamId").isNumber())
				.andReturn();
		long caKhamId = objectMapper.readTree(lichRes.getResponse().getContentAsString())
				.path("data").path("caKhamId").asLong();

		// 2. Bác sĩ bắt đầu khám (CHO_KHAM -> DANG_KHAM)
		BatDauKhamRequest batDauReq = new BatDauKhamRequest("Sốt 38.5 độ, đau họng", "Theo dõi viêm họng cấp");
		mockMvc.perform(post("/api/ca-kham/{id}/bat-dau", caKhamId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + doctorToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(batDauReq)))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.data.trangThai").value("DANG_KHAM"));

		// 3. Bác sĩ chỉ định CLS (BHYT, donGia = 100000, soLuong = 1)
		ChiDinhClsRequest clsReq = new ChiDinhClsRequest(dichVuClsBhytId, 1);
		mockMvc.perform(post("/api/ca-kham/{id}/chi-dinh", caKhamId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + doctorToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(clsReq)))
				.andExpect(status().isCreated())
				.andExpect(jsonPath("$.data.donGia").value(100000.0));

		// 4. Bác sĩ kê đơn thuốc (BHYT, giaBan = 50000, soLuong = 2 -> tienThuoc = 100000)
		KeDonRequest keDonReq = new KeDonRequest(
				caKhamId,
				"Uống sau ăn",
				List.of(new ThuocKeItem(thuocBhytId, 2, "1 viên x 2 lần/ngày", 1, "Uống với nước ấm"))
		);
		MvcResult donRes = mockMvc.perform(post("/api/don-thuoc")
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + doctorToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(keDonReq)))
				.andExpect(status().isCreated())
				.andExpect(jsonPath("$.data.trangThai").value("CHO_XUAT"))
				.andReturn();
		long donThuocId = objectMapper.readTree(donRes.getResponse().getContentAsString())
				.path("data").path("donThuocId").asLong();

		// 5. Bác sĩ kết thúc khám (DANG_KHAM -> HOAN_THANH)
		KetThucKhamRequest ketThucReq = new KetThucKhamRequest("Viêm họng cấp", "Uống thuốc theo đơn");
		mockMvc.perform(post("/api/ca-kham/{id}/ket-thuc", caKhamId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + doctorToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(ketThucReq)))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.data.trangThai").value("HOAN_THANH"));

		// 6. Dược sĩ xuất kho theo FEFO (sp_xuat_kho_fefo) -> phải lấy từ lô hết hạn sớm (LO-FEFO-SOM)
		mockMvc.perform(post("/api/don-thuoc/{id}/xuat-kho", donThuocId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + pharmacistToken))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.data.trangThai").value("DA_XUAT"))
				.andExpect(jsonPath("$.data.chiTietXuatLo[0].soLo").value("LO-FEFO-SOM"))
				.andExpect(jsonPath("$.data.chiTietXuatLo[0].soLuongXuat").value(2));

		LoThuoc loSomAfter = loThuocRepository.findById(loHetHanSomId).orElseThrow();
		LoThuoc loMuonAfter = loThuocRepository.findById(loHetHanMuonId).orElseThrow();
		assertThat(loSomAfter.getSoLuongTon()).isEqualTo(8);
		assertThat(loMuonAfter.getSoLuongTon()).isEqualTo(50);

		// 7. Hành chính lập hóa đơn (sp_lap_hoa_don -> fn_tinh_vien_phi):
		// tienKham = 150000, tienCls = 100000 (BHYT), tienThuoc = 100000 (BHYT)
		// bhytChiTra = (100000 + 100000) * 80% = 160000
		// tongTien = 150000 + 100000 + 100000 - 160000 = 190000
		LapHoaDonRequest lapHdReq = new LapHoaDonRequest(caKhamId);
		MvcResult hdRes = mockMvc.perform(post("/api/hoa-don/lap")
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + receptionistToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(lapHdReq)))
				.andExpect(status().isCreated())
				.andExpect(jsonPath("$.data.trangThai").value("CHO_THANH_TOAN"))
				.andExpect(jsonPath("$.data.tienKham").value(150000.0))
				.andExpect(jsonPath("$.data.tienCls").value(100000.0))
				.andExpect(jsonPath("$.data.tienThuoc").value(100000.0))
				.andExpect(jsonPath("$.data.bhytChiTra").value(160000.0))
				.andExpect(jsonPath("$.data.tongTien").value(190000.0))
				.andReturn();
		long hoaDonId = objectMapper.readTree(hdRes.getResponse().getContentAsString())
				.path("data").path("hoaDonId").asLong();

		// 8. Hành chính xác nhận thanh toán (CHO_THANH_TOAN -> DA_THANH_TOAN)
		mockMvc.perform(post("/api/hoa-don/{id}/thanh-toan", hoaDonId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + receptionistToken))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.data.trangThai").value("DA_THANH_TOAN"))
				.andExpect(jsonPath("$.data.ngayThanhToan").isNotEmpty());

		// 9. Thanh toán lại hóa đơn đã thanh toán -> bị trigger BR14 chặn với HTTP 409
		mockMvc.perform(post("/api/hoa-don/{id}/thanh-toan", hoaDonId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + receptionistToken))
				.andExpect(status().isConflict())
				.andExpect(jsonPath("$.success").value(false))
				.andExpect(jsonPath("$.message", startsWith("BR14:")));
	}

	@Test
	void shouldExposeOpenApiDocs() throws Exception {
		mockMvc.perform(get("/v3/api-docs"))
				.andExpect(status().isOk())
				.andExpect(content().string(containsString("/api/lich-hen")))
				.andExpect(content().string(containsString("/api/ca-kham/{id}/bat-dau")))
				.andExpect(content().string(containsString("/api/don-thuoc")))
				.andExpect(content().string(containsString("/api/don-thuoc/{id}/xuat-kho")))
				.andExpect(content().string(containsString("/api/hoa-don/lap")))
				.andExpect(content().string(containsString("/api/don-thuoc/{id}/lich-su")));
	}

	private String loginAndGetToken(String username, String password) throws Exception {
		LoginRequest loginRequest = new LoginRequest(username, password);
		MvcResult result = mockMvc.perform(post("/api/auth/login")
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(loginRequest)))
				.andExpect(status().isOk())
				.andReturn();
		JsonNode root = objectMapper.readTree(result.getResponse().getContentAsString());
		return root.path("data").path("accessToken").asText();
	}

	private void ensureDatabaseProceduresExist() throws Exception {
		String spKeDon = jdbcTemplate.queryForObject(
				"SELECT to_regprocedure('sp_ke_don(bigint,bigint,jsonb,text,bigint)')::text", String.class);
		String fnLichSu = jdbcTemplate.queryForObject(
				"SELECT to_regprocedure('fn_lich_su_don(bigint)')::text", String.class);
		if (spKeDon == null || fnLichSu == null) {
			ClassPathResource resource = new ClassPathResource("sql/test_v3_v4_compat.sql");
			String sql = new String(resource.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
			jdbcTemplate.execute(sql);
		}

		String spLapHoaDon = jdbcTemplate.queryForObject(
				"SELECT to_regprocedure('sp_lap_hoa_don(bigint,bigint)')::text", String.class);
		String spXuatKho = jdbcTemplate.queryForObject(
				"SELECT to_regprocedure('sp_xuat_kho_fefo(bigint,bigint)')::text", String.class);
		if (spLapHoaDon == null || spXuatKho == null) {
			ClassPathResource resource = new ClassPathResource("sql/test_v5_v6_compat.sql");
			String sql = new String(resource.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
			jdbcTemplate.execute(sql);
		}
	}

	private void ensureDatabaseRolesAndGrants() {
		jdbcTemplate.execute("""
				DO $$
				BEGIN
				    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_receptionist') THEN
				        CREATE ROLE role_receptionist NOLOGIN;
				    END IF;
				    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_doctor') THEN
				        CREATE ROLE role_doctor NOLOGIN;
				    END IF;
				    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_pharmacist') THEN
				        CREATE ROLE role_pharmacist NOLOGIN;
				    END IF;
				    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_admin') THEN
				        CREATE ROLE role_admin NOLOGIN;
				    END IF;
				END $$;

				GRANT USAGE ON SCHEMA public TO role_receptionist, role_doctor, role_pharmacist, role_admin;

				-- role_receptionist (Hành chính - tuân thủ BR13, không đọc nhan_vien)
				GRANT SELECT ON TABLE benh_nhan, khoa_phong, the_bhyt TO role_receptionist;
				GRANT SELECT, INSERT, UPDATE ON TABLE lich_hen, ca_kham, hoa_don TO role_receptionist;
				GRANT USAGE, SELECT ON SEQUENCE lich_hen_lich_hen_id_seq, ca_kham_ca_kham_id_seq, hoa_don_hoa_don_id_seq, seq_hoa_don_ma TO role_receptionist;
				GRANT EXECUTE ON PROCEDURE sp_lap_hoa_don(BIGINT, BIGINT) TO role_receptionist;
				GRANT EXECUTE ON FUNCTION fn_tinh_vien_phi(BIGINT) TO role_receptionist;

				-- role_doctor (Bác sĩ)
				GRANT SELECT ON TABLE benh_nhan, khoa_phong, dich_vu_cls, thuoc, nhan_vien, lich_hen TO role_doctor;
				GRANT SELECT, INSERT, UPDATE ON TABLE ca_kham, chi_tiet_chi_dinh, don_thuoc, chi_tiet_don_thuoc TO role_doctor;
				GRANT USAGE, SELECT ON SEQUENCE ca_kham_ca_kham_id_seq, chi_tiet_chi_dinh_chi_tiet_cd_id_seq, don_thuoc_don_thuoc_id_seq, chi_tiet_don_thuoc_chi_tiet_dt_id_seq, seq_ma_don_thuoc TO role_doctor;
				GRANT EXECUTE ON PROCEDURE sp_ke_don(BIGINT, BIGINT, JSONB, TEXT, BIGINT) TO role_doctor;

				-- role_pharmacist (Dược sĩ)
				GRANT SELECT ON TABLE don_thuoc, chi_tiet_don_thuoc, thuoc, lo_thuoc, chi_tiet_xuat_lo TO role_pharmacist;
				GRANT EXECUTE ON PROCEDURE sp_xuat_kho_fefo(BIGINT, BIGINT) TO role_pharmacist;

				-- role_admin (Quản trị viên)
				GRANT SELECT ON TABLE audit_log, tai_khoan, nhan_vien TO role_admin;
				GRANT EXECUTE ON FUNCTION fn_lich_su_don(BIGINT) TO role_admin;
				""");
	}
}
