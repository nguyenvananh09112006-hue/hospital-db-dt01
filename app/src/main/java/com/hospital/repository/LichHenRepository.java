package com.hospital.repository;

import java.time.LocalDate;
import java.util.List;

import com.hospital.entity.LichHen;
import org.springframework.data.jpa.repository.JpaRepository;

public interface LichHenRepository extends JpaRepository<LichHen, Long> {

	List<LichHen> findByBacSiNhanVienIdAndNgayKham(Long bacSiId, LocalDate ngayKham);
}
