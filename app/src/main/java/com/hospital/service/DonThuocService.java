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
import com.hospital.dto.ThuocKeItem;
import com.hospital.entity.ChiTietDonThuoc;
import com.hospital.entity.DonThuoc;
import com.hospital.exception.BusinessException;
import com.hospital.repository.ChiTietDonThuocRepository;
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
	private final JdbcTemplate jdbcTemplate;
	private final ObjectMapper objectMapper;

	@PersistenceContext
	private EntityManager entityManager;

	public DonThuocService(
			DonThuocRepository donThuocRepository,
			ChiTietDonThuocRepository chiTietDonThuocRepository,
			JdbcTemplate jdbcTemplate,
			ObjectMapper objectMapper
	) {
		this.donThuocRepository = donThuocRepository;
		this.chiTietDonThuocRepository = chiTietDonThuocRepository;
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

	@Transactional(readOnly = true)
	public List<LichSuDonThuocItem> layLichSuSuaDon(Long donThuocId) {
		if (!donThuocRepository.existsById(donThuocId)) {
			throw new BusinessException(HttpStatus.NOT_FOUND, "Không tìm thấy đơn thuốc #" + donThuocId);
		}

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
}
