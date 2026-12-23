package com.hospital.dto;

import io.swagger.v3.oas.annotations.media.Schema;

public record BatDauKhamRequest(
		@Schema(description = "Triệu chứng lâm sàng ban đầu", example = "Sốt nhẹ 38 độ, ho khan 2 ngày")
		String trieuChung,

		@Schema(description = "Chẩn đoán sơ bộ", example = "Viêm đường hô hấp trên")
		String chanDoan
) {
}
