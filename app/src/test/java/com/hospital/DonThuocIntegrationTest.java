package com.hospital;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.List;

import com.hospital.dto.KeDonRequest;
import com.hospital.dto.LoginRequest;
import com.hospital.dto.ThuocKeItem;
import com.hospital.entity.BenhNhan;
import com.hospital.entity.CaKham;
import com.hospital.entity.KhoaPhong;
import com.hospital.entity.LoThuoc;
import com.hospital.entity.NhanVien;
import com.hospital.entity.TaiKhoan;
import com.hospital.entity.Thuoc;
import com.hospital.entity.VaiTro;
import com.hospital.repository.BenhNhanRepository;
import com.hospital.repository.CaKhamRepository;
import com.hospital.repository.DonThuocRepository;
import com.hospital.repository.KhoaPhongRepository;
import com.hospital.repository.LoThuocRepository;
import com.hospital.repository.NhanVienRepository;
import com.hospital.repository.TaiKhoanRepository;
import com.hospital.repository.ThuocRepository;
import com.hospital.repository.VaiTroRepository;
import com.hospital.security.AuthenticatedUser;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.core.io.ClassPathResource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.startsWith;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@AutoConfigureMockMvc
class DonThuocIntegrationTest extends AbstractIntegrationTest {

	@Autowired
	private MockMvc mockMvc;

	@Autowired
	private ObjectMapper objectMapper;

	@Autowired
	private JdbcTemplate jdbcTemplate;

	@Autowired
	private PlatformTransactionManager transactionManager;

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
	private CaKhamRepository caKhamRepository;

	@Autowired
	private ThuocRepository thuocRepository;

	@Autowired
	private LoThuocRepository loThuocRepository;

	@Autowired
	private DonThuocRepository donThuocRepository;

	private Long bacSiTaiKhoanId;
	private Long bacSiNhanVienId;
	private Long caKhamVuotTonId;
	private Long caKhamHopLeId;
	private Long thuocTonItId;
	private Long thuocTonDuId;

	@AfterEach
	void clearSecurityContext() {
		SecurityContextHolder.clearContext();
	}

	@BeforeEach
	void setUpFixtures() throws Exception {
		ensureV3AndV4DatabaseObjectsExist();
		ensureDatabaseRolesAndGrants();

		KhoaPhong khoaNoi = khoaPhongRepository.findByMaKhoa("K_NOI_DT_TEST").orElseGet(() -> {
			KhoaPhong k = new KhoaPhong();
			k.setMaKhoa("K_NOI_DT_TEST");
			k.setTenKhoa("Khoa Nội Kê Đơn");
			k.setLoaiKhoa("KHOA_LAM_SANG");
			return khoaPhongRepository.save(k);
		});

		VaiTro vaiTroBacSi = vaiTroRepository.findByMaVaiTro("BAC_SI").orElseGet(() -> {
			VaiTro vt = new VaiTro();
			vt.setMaVaiTro("BAC_SI");
			vt.setTenVaiTro("Bác sĩ");
			vt.setDbRoleName("role_doctor");
			return vaiTroRepository.save(vt);
		});

		VaiTro vaiTroAdmin = vaiTroRepository.findByMaVaiTro("ADMIN").orElseGet(() -> {
			VaiTro vt = new VaiTro();
			vt.setMaVaiTro("ADMIN");
			vt.setTenVaiTro("Quản trị viên");
			vt.setDbRoleName("role_admin");
			return vaiTroRepository.save(vt);
		});

		NhanVien bacSi = nhanVienRepository.findByMaNhanVien("BS_KEDON_01").orElseGet(() -> {
			NhanVien nv = new NhanVien();
			nv.setMaNhanVien("BS_KEDON_01");
			nv.setHoTen("BS. Nguyễn Minh Tâm");
			nv.setChucDanh("Bác sĩ điều trị");
			nv.setKhoaPhong(khoaNoi);
			return nhanVienRepository.save(nv);
		});
		bacSiNhanVienId = bacSi.getNhanVienId();

		TaiKhoan tkBacSi = taiKhoanRepository.findByTenDangNhapWithDetails("bs.kedon").orElseGet(() -> {
			TaiKhoan tk = new TaiKhoan();
			tk.setNhanVien(bacSi);
			tk.setVaiTro(vaiTroBacSi);
			tk.setTenDangNhap("bs.kedon");
			tk.setMatKhauHash(passwordEncoder.encode("MatKhau@123"));
			tk.setIsActive(Boolean.TRUE);
			return taiKhoanRepository.save(tk);
		});
		bacSiTaiKhoanId = tkBacSi.getTaiKhoanId();

		NhanVien adminNv = nhanVienRepository.findByMaNhanVien("AD_AUDIT_01").orElseGet(() -> {
			NhanVien nv = new NhanVien();
			nv.setMaNhanVien("AD_AUDIT_01");
			nv.setHoTen("Quản trị viên Hệ thống");
			nv.setChucDanh("Quản trị viên");
			nv.setKhoaPhong(khoaNoi);
			return nhanVienRepository.save(nv);
		});

		taiKhoanRepository.findByTenDangNhapWithDetails("admin.audit").orElseGet(() -> {
			TaiKhoan tk = new TaiKhoan();
			tk.setNhanVien(adminNv);
			tk.setVaiTro(vaiTroAdmin);
			tk.setTenDangNhap("admin.audit");
			tk.setMatKhauHash(passwordEncoder.encode("MatKhau@123"));
			tk.setIsActive(Boolean.TRUE);
			return taiKhoanRepository.save(tk);
		});

		BenhNhan benhNhan = benhNhanRepository.findByMaBenhNhan("BN_KEDON_01").orElseGet(() -> {
			BenhNhan bn = new BenhNhan();
			bn.setMaBenhNhan("BN_KEDON_01");
			bn.setHoTen("Trần Thị Bệnh Nhân");
			bn.setNgaySinh(LocalDate.of(1992, 5, 15));
			bn.setGioiTinh("NU");
			return benhNhanRepository.save(bn);
		});

		Thuoc thuocIt = thuocRepository.findByMaThuoc("T_LOW_TEST").orElseGet(() -> {
			Thuoc t = new Thuoc();
			t.setMaThuoc("T_LOW_TEST");
			t.setTenThuoc("Paracetamol 500mg Test");
			t.setHoatChat("Paracetamol");
			t.setDonViTinh("Viên");
			t.setGiaBan(new BigDecimal("2000.00"));
			t.setNguongCanhBao(10);
			t.setThuocBhyt(Boolean.TRUE);
			t = thuocRepository.save(t);

			LoThuoc lo = new LoThuoc();
			lo.setThuoc(t);
			lo.setSoLo("LO-LOW-01");
			lo.setNgaySanXuat(LocalDate.now().minusMonths(2));
			lo.setHanSuDung(LocalDate.now().plusYears(1));
			lo.setSoLuongTon(5);
			loThuocRepository.save(lo);
			return t;
		});
		thuocTonItId = thuocIt.getThuocId();

		Thuoc thuocDu = thuocRepository.findByMaThuoc("T_OK_TEST").orElseGet(() -> {
			Thuoc t = new Thuoc();
			t.setMaThuoc("T_OK_TEST");
			t.setTenThuoc("Vitamin C 500mg Test");
			t.setHoatChat("Acid ascorbic");
			t.setDonViTinh("Viên");
			t.setGiaBan(new BigDecimal("1500.00"));
			t.setNguongCanhBao(10);
			t.setThuocBhyt(Boolean.FALSE);
			t = thuocRepository.save(t);

			LoThuoc lo = new LoThuoc();
			lo.setThuoc(t);
			lo.setSoLo("LO-OK-01");
			lo.setNgaySanXuat(LocalDate.now().minusMonths(2));
			lo.setHanSuDung(LocalDate.now().plusYears(1));
			lo.setSoLuongTon(100);
			loThuocRepository.save(lo);
			return t;
		});
		thuocTonDuId = thuocDu.getThuocId();

		CaKham ckVuotTon = caKhamRepository.findByMaCaKham("CK_VUOT_TON_01").orElseGet(() -> {
			CaKham ck = new CaKham();
			ck.setMaCaKham("CK_VUOT_TON_01");
			ck.setBenhNhan(benhNhan);
			ck.setBacSi(bacSi);
			ck.setKhoaPhong(khoaNoi);
			ck.setTrangThai("DANG_KHAM");
			ck.setTienKham(new BigDecimal("150000.00"));
			return caKhamRepository.save(ck);
		});
		caKhamVuotTonId = ckVuotTon.getCaKhamId();

		CaKham ckHopLe = caKhamRepository.findByMaCaKham("CK_AUDIT_01").orElseGet(() -> {
			CaKham ck = new CaKham();
			ck.setMaCaKham("CK_AUDIT_01");
			ck.setBenhNhan(benhNhan);
			ck.setBacSi(bacSi);
			ck.setKhoaPhong(khoaNoi);
			ck.setTrangThai("DANG_KHAM");
			ck.setTienKham(new BigDecimal("150000.00"));
			return caKhamRepository.save(ck);
		});
		caKhamHopLeId = ckHopLe.getCaKhamId();
	}

	@Test
	void shouldRejectOverStockPrescriptionWithHttp409AndRollback() throws Exception {
		String doctorToken = loginAndGetToken("bs.kedon", "MatKhau@123");

		KeDonRequest request = new KeDonRequest(
				caKhamVuotTonId,
				"Uống sau ăn",
				List.of(new ThuocKeItem(
						thuocTonItId,
						10, // Tồn khả dụng chỉ còn 5 -> phải bị BR03 chặn!
						"Ngày 2 lần, mỗi lần 1 viên",
						5,
						"Uống sau ăn 30 phút"
				))
		);

		mockMvc.perform(post("/api/don-thuoc")
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + doctorToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(request)))
				.andExpect(status().isConflict())
				.andExpect(jsonPath("$.success").value(false))
				.andExpect(jsonPath("$.message", startsWith("BR03:")));

		// Xác nhận toàn bộ giao dịch đã rollback, không có đơn thuốc nào bị lưu
		assertThat(donThuocRepository.findByCaKhamCaKhamId(caKhamVuotTonId)).isEmpty();
	}

	@Test
	void shouldCreatePrescriptionEditAndReturnAuditHistoryViaFnLichSuDon() throws Exception {
		String doctorToken = loginAndGetToken("bs.kedon", "MatKhau@123");

		KeDonRequest request = new KeDonRequest(
				caKhamHopLeId,
				"Uống sau ăn sáng",
				List.of(new ThuocKeItem(
						thuocTonDuId,
						2,
						"Ngày 1 lần, mỗi lần 1 viên",
						2,
						"Uống với nhiều nước"
				))
		);

		MvcResult createResult = mockMvc.perform(post("/api/don-thuoc")
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + doctorToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(request)))
				.andExpect(status().isCreated())
				.andExpect(jsonPath("$.success").value(true))
				.andExpect(jsonPath("$.data.donThuocId").isNumber())
				.andExpect(jsonPath("$.data.trangThai").value("CHO_XUAT"))
				.andExpect(jsonPath("$.data.chiTiet[0].soLuong").value(2))
				.andReturn();

		JsonNode root = objectMapper.readTree(createResult.getResponse().getContentAsString());
		long donThuocId = root.path("data").path("donThuocId").asLong();

		// Giả lập bác sĩ sửa số lượng (2 -> 4) và sửa lời dặn trong giao dịch có SET LOCAL app.current_user_id
		AuthenticatedUser doctorUser = new AuthenticatedUser(
				bacSiTaiKhoanId, bacSiNhanVienId, "bs.kedon", "BAC_SI", "role_doctor"
		);
		SecurityContextHolder.getContext().setAuthentication(
				new UsernamePasswordAuthenticationToken(
						doctorUser, null, List.of(new SimpleGrantedAuthority("ROLE_BAC_SI"))
				)
		);
		TransactionTemplate tx = new TransactionTemplate(transactionManager);
		tx.executeWithoutResult(status -> {
			jdbcTemplate.update(
					"UPDATE chi_tiet_don_thuoc SET so_luong = ? WHERE don_thuoc_id = ?",
					4, donThuocId
			);
			jdbcTemplate.update(
					"UPDATE don_thuoc SET loi_dan = ? WHERE don_thuoc_id = ?",
					"Uống sau ăn sáng và tối", donThuocId
			);
		});
		SecurityContextHolder.clearContext();

		// Đăng nhập Quản trị viên (UC16) và gọi GET /api/don-thuoc/{id}/lich-su
		String adminToken = loginAndGetToken("admin.audit", "MatKhau@123");

		mockMvc.perform(get("/api/don-thuoc/{id}/lich-su", donThuocId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + adminToken))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.success").value(true))
				.andExpect(jsonPath("$.data[*].truong", hasItem("so_luong")))
				.andExpect(jsonPath("$.data[*].giaTriCu", hasItem("2")))
				.andExpect(jsonPath("$.data[*].giaTriMoi", hasItem("4")))
				.andExpect(jsonPath("$.data[*].truong", hasItem("loi_dan")))
				.andExpect(jsonPath("$.data[*].giaTriMoi", hasItem("Uống sau ăn sáng và tối")))
				.andExpect(jsonPath("$.data[0].nguoiSua", containsString("bs.kedon")));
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

	private void ensureV3AndV4DatabaseObjectsExist() throws Exception {
		String spExists = jdbcTemplate.queryForObject(
				"SELECT to_regprocedure('sp_ke_don(bigint,bigint,jsonb,text,bigint)')::text",
				String.class
		);
		String fnExists = jdbcTemplate.queryForObject(
				"SELECT to_regprocedure('fn_lich_su_don(bigint)')::text",
				String.class
		);
		if (spExists == null || fnExists == null) {
			ClassPathResource resource = new ClassPathResource("sql/test_v3_v4_compat.sql");
			String sql = new String(resource.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
			jdbcTemplate.execute(sql);
		}
	}

	private void ensureDatabaseRolesAndGrants() {
		jdbcTemplate.execute("""
				DO $$
				BEGIN
				    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_doctor') THEN
				        CREATE ROLE role_doctor NOLOGIN;
				    END IF;
				    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_admin') THEN
				        CREATE ROLE role_admin NOLOGIN;
				    END IF;
				END $$;
				GRANT USAGE ON SCHEMA public TO role_doctor, role_admin;
				GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA public TO role_doctor, role_admin;
				GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO role_doctor, role_admin;
				GRANT EXECUTE ON PROCEDURE sp_ke_don(BIGINT, BIGINT, JSONB, TEXT, BIGINT) TO role_doctor;
				GRANT EXECUTE ON FUNCTION fn_lich_su_don(BIGINT) TO role_admin;
				""");
	}
}
