package com.hospital.service;

import com.hospital.dto.BatDauKhamRequest;
import com.hospital.dto.CaKhamResponse;
import com.hospital.dto.ChiDinhClsRequest;
import com.hospital.dto.ChiTietChiDinhResponse;
import com.hospital.dto.KetThucKhamRequest;
import com.hospital.entity.CaKham;
import com.hospital.entity.ChiTietChiDinh;
import com.hospital.entity.DichVuCls;
import com.hospital.exception.BusinessException;
import com.hospital.repository.CaKhamRepository;
import com.hospital.repository.ChiTietChiDinhRepository;
import com.hospital.repository.DichVuClsRepository;
import com.hospital.security.AuthenticatedUser;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class CaKhamService {

	private final CaKhamRepository caKhamRepository;
	private final DichVuClsRepository dichVuClsRepository;
	private final ChiTietChiDinhRepository chiTietChiDinhRepository;

	public CaKhamService(
			CaKhamRepository caKhamRepository,
			DichVuClsRepository dichVuClsRepository,
			ChiTietChiDinhRepository chiTietChiDinhRepository
	) {
		this.caKhamRepository = caKhamRepository;
		this.dichVuClsRepository = dichVuClsRepository;
		this.chiTietChiDinhRepository = chiTietChiDinhRepository;
	}

	@Transactional
	public CaKhamResponse batDauKham(Long caKhamId, BatDauKhamRequest request, AuthenticatedUser currentUser) {
		CaKham caKham = findAndVerifyDoctorOwnership(caKhamId, currentUser);

		if (!"CHO_KHAM".equals(caKham.getTrangThai())) {
			throw new BusinessException(HttpStatus.CONFLICT,
					"BR02: Chỉ bắt đầu khám khi ca khám đang ở trạng thái CHO_KHAM (hiện tại: " + caKham.getTrangThai() + ")");
		}

		caKham.setTrangThai("DANG_KHAM");
		if (request != null) {
			if (request.trieuChung() != null) {
				caKham.setTrieuChung(request.trieuChung());
			}
			if (request.chanDoan() != null) {
				caKham.setChanDoan(request.chanDoan());
			}
		}

		caKham = caKhamRepository.saveAndFlush(caKham);
		return toCaKhamResponse(caKham);
	}

	@Transactional
	public ChiTietChiDinhResponse chiDinhCls(Long caKhamId, ChiDinhClsRequest request, AuthenticatedUser currentUser) {
		CaKham caKham = findAndVerifyDoctorOwnership(caKhamId, currentUser);

		if (!"DANG_KHAM".equals(caKham.getTrangThai())) {
			throw new BusinessException(HttpStatus.CONFLICT,
					"BR02: Chỉ được chỉ định cận lâm sàng khi ca khám đang DANG_KHAM (hiện tại: " + caKham.getTrangThai() + ")");
		}

		DichVuCls dichVu = dichVuClsRepository.findById(request.dichVuClsId())
				.orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND,
						"Không tìm thấy dịch vụ CLS #" + request.dichVuClsId()));

		if (!Boolean.TRUE.equals(dichVu.getIsActive())) {
			throw new BusinessException(HttpStatus.BAD_REQUEST,
					"Dịch vụ CLS " + dichVu.getMaDichVu() + " đã ngừng sử dụng");
		}

		ChiTietChiDinh chiDinh = new ChiTietChiDinh();
		chiDinh.setCaKham(caKham);
		chiDinh.setDichVuCls(dichVu);
		chiDinh.setSoLuong(request.soLuong() != null ? request.soLuong() : 1);
		chiDinh.setDonGia(dichVu.getDonGia());
		chiDinh.setTrangThai("CHO_THUC_HIEN");

		chiDinh = chiTietChiDinhRepository.saveAndFlush(chiDinh);

		return new ChiTietChiDinhResponse(
				chiDinh.getChiTietCdId(),
				caKham.getCaKhamId(),
				dichVu.getDichVuClsId(),
				dichVu.getMaDichVu(),
				dichVu.getTenDichVu(),
				chiDinh.getSoLuong(),
				chiDinh.getDonGia(),
				chiDinh.getTrangThai()
		);
	}

	@Transactional
	public CaKhamResponse ketThucKham(Long caKhamId, KetThucKhamRequest request, AuthenticatedUser currentUser) {
		CaKham caKham = findAndVerifyDoctorOwnership(caKhamId, currentUser);

		if (!"DANG_KHAM".equals(caKham.getTrangThai())) {
			throw new BusinessException(HttpStatus.CONFLICT,
					"BR02: Chỉ kết thúc ca khám khi đang ở trạng thái DANG_KHAM (hiện tại: " + caKham.getTrangThai() + ")");
		}

		caKham.setChanDoan(request.chanDoan());
		if (request.huongDieuTri() != null) {
			caKham.setHuongDieuTri(request.huongDieuTri());
		}
		caKham.setTrangThai("HOAN_THANH");

		caKham = caKhamRepository.saveAndFlush(caKham);
		return toCaKhamResponse(caKham);
	}

	private CaKham findAndVerifyDoctorOwnership(Long caKhamId, AuthenticatedUser currentUser) {
		CaKham caKham = caKhamRepository.findById(caKhamId)
				.orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND,
						"Không tìm thấy ca khám #" + caKhamId));

		if (!caKham.getBacSi().getNhanVienId().equals(currentUser.nhanVienId())) {
			throw new BusinessException(HttpStatus.FORBIDDEN,
					"BR12: Bác sĩ chỉ được thao tác trên ca khám do chính mình phụ trách");
		}
		return caKham;
	}

	private CaKhamResponse toCaKhamResponse(CaKham ck) {
		return new CaKhamResponse(
				ck.getCaKhamId(),
				ck.getMaCaKham(),
				ck.getBenhNhan().getBenhNhanId(),
				ck.getBacSi().getNhanVienId(),
				ck.getKhoaPhong().getKhoaPhongId(),
				ck.getTrieuChung(),
				ck.getChanDoan(),
				ck.getHuongDieuTri(),
				ck.getTienKham(),
				ck.getTrangThai()
		);
	}
}
