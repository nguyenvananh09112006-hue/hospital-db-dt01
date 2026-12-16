package com.hospital.dto;

import java.util.List;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

public record KeDonRequest(
		@NotNull(message = "Mã ca khám không được để trống")
		Long caKhamId,

		String loiDan,

		@NotEmpty(message = "Danh sách thuốc không được rỗng")
		List<@Valid ThuocKeItem> danhSachThuoc
) {
}
