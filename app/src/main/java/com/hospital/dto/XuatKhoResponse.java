package com.hospital.dto;

import java.time.OffsetDateTime;
import java.util.List;

public record XuatKhoResponse(
		Long donThuocId,
		String maDonThuoc,
		String trangThai,
		Long duocSiXuatId,
		OffsetDateTime thoiGianXuat,
		List<XuatLoResponse> chiTietXuatLo
) {
}
