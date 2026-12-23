package com.hospital.service;

import java.sql.CallableStatement;
import java.sql.Types;
import java.time.OffsetDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import com.hospital.dto.ChiTietDonThuocResponse;
import com.hospital.dto.DonThuocResponse;
import com.hospital.dto.KeDonRequest;
import com.hospital.dto.LichSuDonThuocItem;
import com.hospital.dto.SuaDonThuocRequest;
import com.hospital.dto.ThuocKeItem;
import com.hospital.dto.XuatKhoResponse;
import com.hospital.dto.XuatLoResponse;
import com.hospital.entity.ChiTietDonThuoc;
import com.hospital.entity.ChiTietXuatLo;
import com.hospital.entity.DonThuoc;
import com.hospital.exception.BusinessException;
import com.hospital.repository.ChiTietDonThuocRepository;
import com.hospital.repository.ChiTietXuatLoRepository;
import com.hospital.repository.DonThuocRepository;
import com.hospital.security.AuthenticatedUser;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import org.hibernate.Session;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import tools.jackson.databind.ObjectMapper;

@Service
public class DonThuocService {

	private final DonThuocRepository donThuocRepository;
	private final ChiTietDonThuocRepository chiTietDonThuocRepository;
	private final ChiTietXuatLoRepository chiTietXuatLoRepository;
	private final JdbcTemplate jdbcTemplate;
	private final ObjectMapper objectMapper;

	@PersistenceContext
	private EntityManager entityManager;

	public DonThuocService(
			DonThuocRepository donThuocRepository,
			ChiTietDonThuocRepository chiTietDonThuocRepository,
			ChiTietXuatLoRepository chiTietXuatLoRepository,
			JdbcTemplate jdbcTemplate,
			ObjectMapper objectMapper
	) {
		this.donThuocRepository = donThuocRepository;
		this.chiTietDonThuocRepository = chiTietDonThuocRepository;
		this.chiTietXuatLoRepository = chiTietXuatLoRepository;
		this.jdbcTemplate = jdbcTemplate;
		this.objectMapper = objectMapper;
	}

	@Transactional
	public DonThuocResponse keDon(KeDonRequest request, AuthenticatedUser currentUser) {
		String dsThuocJson = serializeDanhSachThuoc(request.danhSachThuoc());

		Session session = entityManager.unwrap(Session.class);
		Long donThuocId = session.doReturningWork(connection -> {
			try (CallableStatement cs = connection.prepareCall(
					"CALL sp_ke_don(?, ?, CAST(? AS jsonb), ?, ?)"
			)) {
				cs.setLong(1, request.caKhamId());
				cs.setLong(2, currentUser.nhanVienId());
				cs.setString(3, dsThuocJson);
				if (request.loiDan() != null) {
					cs.setString(4, request.loiDan());
				} else {
					cs.setNull(4, Types.VARCHAR);
				}
				cs.setNull(5, Types.BIGINT);
				cs.registerOutParameter(5, Types.BIGINT);
				cs.execute();
				long id = cs.getLong(5);
				return cs.wasNull() ? null : id;
			}
		});

		if (donThuocId == null) {
			throw new BusinessException(HttpStatus.INTERNAL_SERVER_ERROR, "Không tạo được đơn thuốc");
		}

		return loadDonThuocResponse(donThuocId);
	}

	@Transactional
	public DonThuocResponse suaDon(Long donThuocId, SuaDonThuocRequest request, AuthenticatedUser currentUser) {
		DonThuoc donThuoc = donThuocRepository.findById(donThuocId)
				.orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND, "Không tìm thấy đơn thuốc #" + donThuocId));

		if (!donThuoc.getBacSi().getNhanVienId().equals(currentUser.nhanVienId())) {
			throw new BusinessException(HttpStatus.FORBIDDEN,
					"BR12: Bác sĩ chỉ được sửa đơn thuốc do chính mình kê");
		}

		boolean changed = false;
		if (request.loiDan() != null) {
			donThuoc.setLoiDan(request.loiDan());
			donThuocRepository.saveAndFlush(donThuoc);
			changed = true;
		}

		if (request.thuocId() != null && request.soLuongMoi() != null) {
			List<ChiTietDonThuoc> lines = chiTietDonThuocRepository.findByDonThuocIdWithThuoc(donThuocId);
			ChiTietDonThuoc target = lines.stream()
					.filter(ct -> ct.getThuoc().getThuocId().equals(request.thuocId()))
					.findFirst()
					.orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND,
							"Không tìm thấy thuốc #" + request.thuocId() + " trong đơn #" + donThuocId));
			target.setSoLuong(request.soLuongMoi());
			chiTietDonThuocRepository.saveAndFlush(target);
			changed = true;
		}

		if (!changed) {
			throw new BusinessException(HttpStatus.BAD_REQUEST, "Cần cung cấp lời dặn mới hoặc (thuocId, soLuongMoi)");
		}

		return loadDonThuocResponse(donThuocId);
	}

	@Transactional
	public XuatKhoResponse xuatKhoFefo(Long donThuocId, AuthenticatedUser currentUser) {
		Session session = entityManager.unwrap(Session.class);
		session.doWork(connection -> {
			try (CallableStatement cs = connection.prepareCall("CALL sp_xuat_kho_fefo(?, ?)")) {
				cs.setLong(1, donThuocId);
				cs.setLong(2, currentUser.nhanVienId());
				cs.execute();
			}
		});

		entityManager.clear();

		DonThuoc donThuoc = donThuocRepository.findById(donThuocId)
				.orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND, "Không tìm thấy đơn thuốc #" + donThuocId));

		List<XuatLoResponse> xuatLo = chiTietXuatLoRepository.findByDonThuocIdWithDetails(donThuocId)
				.stream()
				.map(this::toXuatLoResponse)
				.toList();

		return new XuatKhoResponse(
				donThuoc.getDonThuocId(),
				donThuoc.getMaDonThuoc(),
				donThuoc.getTrangThai(),
				donThuoc.getDuocSiXuat() != null ? donThuoc.getDuocSiXuat().getNhanVienId() : null,
				donThuoc.getThoiGianXuat(),
				xuatLo
		);
	}

	@Transactional(readOnly = true)
	public List<LichSuDonThuocItem> layLichSuSuaDon(Long donThuocId) {
		// Theo BR13 (ma trận 2.7.2), role_admin chỉ đọc audit_log và gọi fn_lich_su_don,
		// không truy vấn trực tiếp bảng don_thuoc để tránh lỗi permission denied.
		return jdbcTemplate.query(
				"""
				SELECT thoi_diem, nguoi_sua, ten_bang, hanh_dong, truong, gia_tri_cu, gia_tri_moi
				FROM fn_lich_su_don(?)
				""",
				(rs, rowNum) -> new LichSuDonThuocItem(
						rs.getObject("thoi_diem", OffsetDateTime.class),
						rs.getString("nguoi_sua"),
						rs.getString("ten_bang"),
						rs.getString("hanh_dong"),
						rs.getString("truong"),
						rs.getString("gia_tri_cu"),
						rs.getString("gia_tri_moi")
				),
				donThuocId
		);
	}

	private DonThuocResponse loadDonThuocResponse(Long donThuocId) {
		DonThuoc donThuoc = donThuocRepository.findById(donThuocId)
				.orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND, "Không tìm thấy đơn thuốc #" + donThuocId));

		List<ChiTietDonThuocResponse> chiTiet = chiTietDonThuocRepository
				.findByDonThuocIdWithThuoc(donThuocId)
				.stream()
				.map(this::toChiTietResponse)
				.toList();

		return new DonThuocResponse(
				donThuoc.getDonThuocId(),
				donThuoc.getMaDonThuoc(),
				donThuoc.getCaKham().getCaKhamId(),
				donThuoc.getBacSi().getNhanVienId(),
				donThuoc.getTrangThai(),
				donThuoc.getLoiDan(),
				donThuoc.getNgayKe(),
				chiTiet
		);
	}

	private String serializeDanhSachThuoc(List<ThuocKeItem> items) {
		List<Map<String, Object>> payload = items.stream()
				.map(item -> {
					Map<String, Object> row = new LinkedHashMap<>();
					row.put("thuoc_id", item.thuocId());
					row.put("so_luong", item.soLuong());
					row.put("lieu_dung", item.lieuDung());
					row.put("so_ngay_dung", item.soNgayDung());
					row.put("cach_dung", item.cachDung());
					return row;
				})
				.toList();
		return objectMapper.writeValueAsString(payload);
	}

	private ChiTietDonThuocResponse toChiTietResponse(ChiTietDonThuoc ct) {
		return new ChiTietDonThuocResponse(
				ct.getChiTietDtId(),
				ct.getThuoc().getThuocId(),
				ct.getThuoc().getMaThuoc(),
				ct.getThuoc().getTenThuoc(),
				ct.getSoLuong(),
				ct.getDonGia(),
				ct.getLieuDung(),
				ct.getSoNgayDung(),
				ct.getCachDung()
		);
	}

	private XuatLoResponse toXuatLoResponse(ChiTietXuatLo xl) {
		return new XuatLoResponse(
				xl.getChiTietXlId(),
				xl.getChiTietDonThuoc().getChiTietDtId(),
				xl.getLoThuoc().getLoThuocId(),
				xl.getLoThuoc().getSoLo(),
				xl.getLoThuoc().getHanSuDung(),
				xl.getSoLuongXuat()
		);
	}
}
