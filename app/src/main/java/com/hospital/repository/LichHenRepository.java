package com.hospital.repository;

import java.time.LocalDate;
import java.util.List;

import com.hospital.entity.LichHen;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface LichHenRepository extends JpaRepository<LichHen, Long> {

	List<LichHen> findByBacSiNhanVienIdAndNgayKham(Long bacSiId, LocalDate ngayKham);

	@Query("""
			SELECT lh FROM LichHen lh
			JOIN FETCH lh.benhNhan
			JOIN FETCH lh.khoaPhong
			WHERE lh.ngayKham = :ngayKham
			ORDER BY lh.caKham ASC, lh.soThuTu ASC
			""")
	List<LichHen> findByNgayKhamWithDetails(@Param("ngayKham") LocalDate ngayKham);
}
