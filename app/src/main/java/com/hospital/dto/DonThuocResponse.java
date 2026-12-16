package com.hospital.dto;

import java.time.OffsetDateTime;
import java.util.List;

public record DonThuocResponse(
		Long donThuocId,
		String maDonThuoc,
		Long caKhamId,
		Long bacSiId,
		String trangThai,
		String loiDan,
		OffsetDateTime ngayKe,
		List<ChiTietDonThuocResponse> chiTiet
) {
}
