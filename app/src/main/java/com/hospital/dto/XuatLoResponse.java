package com.hospital.dto;

import java.time.LocalDate;

public record XuatLoResponse(
		Long chiTietXlId,
		Long chiTietDtId,
		Long loThuocId,
		String soLo,
		LocalDate hanSuDung,
		Integer soLuongXuat
) {
}
