package com.hospital.dto;

import java.math.BigDecimal;

public record CaKhamResponse(
		Long caKhamId,
		String maCaKham,
		Long benhNhanId,
		Long bacSiId,
		Long khoaPhongId,
		String trieuChung,
		String chanDoan,
		String huongDieuTri,
		BigDecimal tienKham,
		String trangThai
) {
}
