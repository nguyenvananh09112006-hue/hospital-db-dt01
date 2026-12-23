package com.hospital.service;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

import com.hospital.dto.DatLichRequest;
import com.hospital.dto.LichHenResponse;
import com.hospital.entity.BenhNhan;
import com.hospital.entity.CaKham;
import com.hospital.entity.KhoaPhong;
import com.hospital.entity.LichHen;
import com.hospital.entity.NhanVien;
import com.hospital.exception.BusinessException;
import com.hospital.repository.BenhNhanRepository;
import com.hospital.repository.CaKhamRepository;
import com.hospital.repository.KhoaPhongRepository;
import com.hospital.repository.LichHenRepository;
import com.hospital.repository.NhanVienRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class LichHenService {

	private static final BigDecimal DEFAULT_TIEN_KHAM = new BigDecimal("150000.00");
	private static final DateTimeFormatter MA_CA_DATE_FMT = DateTimeFormatter.ofPattern("yyMMdd");

	private final LichHenRepository lichHenRepository;
	private final CaKhamRepository caKhamRepository;
	private final BenhNhanRepository benhNhanRepository;
	private final KhoaPhongRepository khoaPhongRepository;
	private final NhanVienRepository nhanVienRepository;

	public LichHenService(
			LichHenRepository lichHenRepository,
			CaKhamRepository caKhamRepository,
			BenhNhanRepository benhNhanRepository,
			KhoaPhongRepository khoaPhongRepository,
			NhanVienRepository nhanVienRepository
	) {
		this.lichHenRepository = lichHenRepository;
		this.caKhamRepository = caKhamRepository;
		this.benhNhanRepository = benhNhanRepository;
		this.khoaPhongRepository = khoaPhongRepository;
		this.nhanVienRepository = nhanVienRepository;
	}

	@Transactional
	public LichHenResponse datLich(DatLichRequest request) {
		BenhNhan benhNhan = benhNhanRepository.findById(request.benhNhanId())
				.orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND,
						"Không tìm thấy bệnh nhân #" + request.benhNhanId()));

		KhoaPhong khoaPhong = khoaPhongRepository.findById(request.khoaPhongId())
				.orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND,
						"Không tìm thấy khoa/phòng #" + request.khoaPhongId()));

		// Dùng getReferenceById để không đọc trực tiếp bảng nhan_vien (tôn trọng BR13 với role_receptionist)
		NhanVien bacSiRef = nhanVienRepository.getReferenceById(request.bacSiId());

		LichHen lichHen = new LichHen();
		lichHen.setBenhNhan(benhNhan);
		lichHen.setBacSi(bacSiRef);
		lichHen.setKhoaPhong(khoaPhong);
		lichHen.setNgayKham(request.ngayKham());
		lichHen.setCaKham(request.caKham());
		lichHen.setSoThuTu(request.soThuTu());
		lichHen.setTrangThai("CHO_KHAM");

		// flush ngay để bắt vi phạm uq_lich_hen_bac_si_khung_gio (BR01) và trả HTTP 409
		lichHen = lichHenRepository.saveAndFlush(lichHen);

		Long caKhamId = null;
		String maCaKham = null;
		if (!Boolean.FALSE.equals(request.taoCaKham())) {
			CaKham caKham = new CaKham();
			maCaKham = "CK" + request.ngayKham().format(MA_CA_DATE_FMT) + "-" + lichHen.getLichHenId();
			caKham.setMaCaKham(maCaKham);
			caKham.setBenhNhan(benhNhan);
			caKham.setBacSi(bacSiRef);
			caKham.setKhoaPhong(khoaPhong);
			caKham.setLichHen(lichHen);
			caKham.setThoiGianKham(OffsetDateTime.now());
			caKham.setTienKham(request.tienKham() != null ? request.tienKham() : DEFAULT_TIEN_KHAM);
			caKham.setTrangThai("CHO_KHAM");
			caKham = caKhamRepository.saveAndFlush(caKham);
			caKhamId = caKham.getCaKhamId();
		}

		return new LichHenResponse(
				lichHen.getLichHenId(),
				caKhamId,
				maCaKham,
				benhNhan.getBenhNhanId(),
				benhNhan.getHoTen(),
				request.bacSiId(),
				null,
				khoaPhong.getKhoaPhongId(),
				lichHen.getNgayKham(),
				lichHen.getCaKham(),
				lichHen.getSoThuTu(),
				lichHen.getTrangThai()
		);
	}

	@Transactional(readOnly = true)
	public List<LichHenResponse> layLichHenTheoNgay(LocalDate ngayKham) {
		LocalDate targetDate = ngayKham != null ? ngayKham : LocalDate.now();
		return lichHenRepository.findByNgayKhamWithDetails(targetDate).stream()
				.map(lh -> new LichHenResponse(
						lh.getLichHenId(),
						null,
						null,
						lh.getBenhNhan().getBenhNhanId(),
						lh.getBenhNhan().getHoTen(),
						lh.getBacSi().getNhanVienId(),
						null,
						lh.getKhoaPhong().getKhoaPhongId(),
						lh.getNgayKham(),
						lh.getCaKham(),
						lh.getSoThuTu(),
						lh.getTrangThai()
				))
				.toList();
	}
}
