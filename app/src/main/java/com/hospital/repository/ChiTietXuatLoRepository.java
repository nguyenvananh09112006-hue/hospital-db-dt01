package com.hospital.repository;

import java.util.List;

import com.hospital.entity.ChiTietXuatLo;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ChiTietXuatLoRepository extends JpaRepository<ChiTietXuatLo, Long> {

	List<ChiTietXuatLo> findByChiTietDonThuocChiTietDtId(Long chiTietDtId);

	@Query("""
			SELECT xl FROM ChiTietXuatLo xl
			JOIN FETCH xl.loThuoc lo
			JOIN FETCH xl.chiTietDonThuoc ct
			WHERE ct.donThuoc.donThuocId = :donThuocId
			ORDER BY lo.hanSuDung ASC, xl.chiTietXlId ASC
			""")
	List<ChiTietXuatLo> findByDonThuocIdWithDetails(@Param("donThuocId") Long donThuocId);
}
