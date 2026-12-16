package com.hospital.dto;

import java.time.OffsetDateTime;

public record LichSuDonThuocItem(
		OffsetDateTime thoiDiem,
		String nguoiSua,
		String tenBang,
		String hanhDong,
		String truong,
		String giaTriCu,
		String giaTriMoi
) {
}
