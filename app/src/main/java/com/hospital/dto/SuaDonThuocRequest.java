package com.hospital.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Min;

public record SuaDonThuocRequest(
		@Schema(description = "Lời dặn mới của bác sĩ (tuỳ chọn)", example = "Uống sau ăn sáng và tối, kiêng đồ lạnh")
		String loiDan,

		@Schema(description = "ID thuốc cần đổi số lượng (tuỳ chọn)", example = "3")
		Long thuocId,

		@Schema(description = "Số lượng mới cho thuốc được chọn (tuỳ chọn, >= 1)", example = "4")
		@Min(value = 1, message = "Số lượng mới phải lớn hơn 0")
		Integer soLuongMoi
) {
}
