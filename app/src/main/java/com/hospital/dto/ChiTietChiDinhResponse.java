package com.hospital.dto;

import java.math.BigDecimal;

public record ChiTietChiDinhResponse(
		Long chiTietCdId,
		Long caKhamId,
		Long dichVuClsId,
		String maDichVu,
		String tenDichVu,
		Integer soLuong,
		BigDecimal donGia,
		String trangThai
) {
}
