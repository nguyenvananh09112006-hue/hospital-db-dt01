package com.hospital.dto;

import java.time.LocalDate;

public record LichHenResponse(
		Long lichHenId,
		Long caKhamId,
		String maCaKham,
		Long benhNhanId,
		String tenBenhNhan,
		Long bacSiId,
		String tenBacSi,
		Long khoaPhongId,
		LocalDate ngayKham,
		String caKham,
		Integer soThuTu,
		String trangThai
) {
}
