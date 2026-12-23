package com.hospital.dto;

import java.math.BigDecimal;
import java.time.OffsetDateTime;

public record HoaDonResponse(
		Long hoaDonId,
		String maHoaDon,
		Long caKhamId,
		Long thuNganId,
		BigDecimal tienKham,
		BigDecimal tienCls,
		BigDecimal tienThuoc,
		BigDecimal bhytChiTra,
		BigDecimal tongTien,
		String trangThai,
		OffsetDateTime ngayLap,
		OffsetDateTime ngayThanhToan
) {
}
