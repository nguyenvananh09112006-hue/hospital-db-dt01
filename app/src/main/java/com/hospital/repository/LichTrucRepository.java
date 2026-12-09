package com.hospital.repository;

import java.time.LocalDate;
import java.util.List;

import com.hospital.entity.LichTruc;
import org.springframework.data.jpa.repository.JpaRepository;

public interface LichTrucRepository extends JpaRepository<LichTruc, Long> {

	List<LichTruc> findByNhanVienNhanVienIdAndNgayTrucBetween(Long nhanVienId, LocalDate from, LocalDate to);
}
