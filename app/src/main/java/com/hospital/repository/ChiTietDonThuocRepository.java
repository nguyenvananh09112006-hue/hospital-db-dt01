package com.hospital.repository;

import java.util.List;

import com.hospital.entity.ChiTietDonThuoc;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ChiTietDonThuocRepository extends JpaRepository<ChiTietDonThuoc, Long> {

	List<ChiTietDonThuoc> findByDonThuocDonThuocId(Long donThuocId);

	@Query("""
			SELECT ct FROM ChiTietDonThuoc ct
			JOIN FETCH ct.thuoc
			WHERE ct.donThuoc.donThuocId = :donThuocId
			ORDER BY ct.chiTietDtId
			""")
	List<ChiTietDonThuoc> findByDonThuocIdWithThuoc(@Param("donThuocId") Long donThuocId);
}
