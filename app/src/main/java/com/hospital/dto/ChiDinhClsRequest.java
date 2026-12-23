package com.hospital.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

public record ChiDinhClsRequest(
		@Schema(description = "ID dịch vụ cận lâm sàng", example = "1")
		@NotNull(message = "Mã dịch vụ CLS không được để trống")
		Long dichVuClsId,

		@Schema(description = "Số lượng thực hiện (mặc định 1)", example = "1")
		@Min(value = 1, message = "Số lượng phải lớn hơn 0")
		Integer soLuong
) {
}
