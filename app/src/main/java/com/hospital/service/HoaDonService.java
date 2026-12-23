package com.hospital.service;

import java.sql.CallableStatement;

import com.hospital.dto.HoaDonResponse;
import com.hospital.dto.LapHoaDonRequest;
import com.hospital.entity.HoaDon;
import com.hospital.exception.BusinessException;
import com.hospital.repository.HoaDonRepository;
import com.hospital.security.AuthenticatedUser;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import org.hibernate.Session;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class HoaDonService {

	private final HoaDonRepository hoaDonRepository;
	private final JdbcTemplate jdbcTemplate;

	@PersistenceContext
	private EntityManager entityManager;

	public HoaDonService(HoaDonRepository hoaDonRepository, JdbcTemplate jdbcTemplate) {
		this.hoaDonRepository = hoaDonRepository;
		this.jdbcTemplate = jdbcTemplate;
	}

	@Transactional
	public HoaDonResponse lapHoaDon(LapHoaDonRequest request, AuthenticatedUser currentUser) {
		Session session = entityManager.unwrap(Session.class);
		session.doWork(connection -> {
			try (CallableStatement cs = connection.prepareCall("CALL sp_lap_hoa_don(?, ?)")) {
				cs.setLong(1, request.caKhamId());
				cs.setLong(2, currentUser.nhanVienId());
				cs.execute();
			}
		});

		entityManager.clear();

		HoaDon hoaDon = hoaDonRepository
				.findFirstByCaKhamCaKhamIdAndTrangThaiNotOrderByHoaDonIdDesc(request.caKhamId(), "DA_HUY")
				.orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND,
						"Không tìm thấy hóa đơn vừa lập cho ca khám #" + request.caKhamId()));

		return toResponse(hoaDon);
	}

	@Transactional
	public HoaDonResponse thanhToan(Long hoaDonId, AuthenticatedUser currentUser) {
		if (!hoaDonRepository.existsById(hoaDonId)) {
			throw new BusinessException(HttpStatus.NOT_FOUND, "Không tìm thấy hóa đơn #" + hoaDonId);
		}

		// Chỉ cập nhật đúng 3 cột được BR14 cho phép (tránh Hibernate ghi lại các cột bất biến như ngay_lap)
		jdbcTemplate.update(
				"""
				UPDATE hoa_don
				SET trang_thai = 'DA_THANH_TOAN',
				    thu_ngan_id = ?,
				    ngay_thanh_toan = CURRENT_TIMESTAMP
				WHERE hoa_don_id = ?
				""",
				currentUser.nhanVienId(),
				hoaDonId
		);

		entityManager.clear();

		HoaDon updated = hoaDonRepository.findById(hoaDonId)
				.orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND, "Không tìm thấy hóa đơn #" + hoaDonId));

		return toResponse(updated);
	}

	private HoaDonResponse toResponse(HoaDon hd) {
		return new HoaDonResponse(
				hd.getHoaDonId(),
				hd.getMaHoaDon(),
				hd.getCaKham().getCaKhamId(),
				hd.getThuNgan() != null ? hd.getThuNgan().getNhanVienId() : null,
				hd.getTienKham(),
				hd.getTienCls(),
				hd.getTienThuoc(),
				hd.getBhytChiTra(),
				hd.getTongTien(),
				hd.getTrangThai(),
				hd.getNgayLap(),
				hd.getNgayThanhToan()
		);
	}
}
