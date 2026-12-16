package com.hospital.dto;

import java.math.BigDecimal;

public record ChiTietDonThuocResponse(
		Long chiTietDtId,
		Long thuocId,
		String maThuoc,
		String tenThuoc,
		Integer soLuong,
		BigDecimal donGia,
		String lieuDung,
		Integer soNgayDung,
		String cachDung
) {
}
