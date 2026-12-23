package com.hospital.dto;

import java.util.List;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

@Schema(description = "Yêu cầu kê đơn thuốc qua sp_ke_don")
public record KeDonRequest(
		@Schema(description = "ID ca khám đang ở trạng thái DANG_KHAM", example = "1")
		@NotNull(message = "Mã ca khám không được để trống")
		Long caKhamId,

		@Schema(description = "Lời dặn của bác sĩ", example = "Uống sau ăn, tái khám sau 7 ngày")
		String loiDan,

		@Schema(description = "Danh sách thuốc kê trong đơn")
		@NotEmpty(message = "Danh sách thuốc không được rỗng")
		List<@Valid ThuocKeItem> danhSachThuoc
) {
}
