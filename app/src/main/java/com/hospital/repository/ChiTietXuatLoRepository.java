package com.hospital.repository;

import java.util.List;

import com.hospital.entity.ChiTietXuatLo;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ChiTietXuatLoRepository extends JpaRepository<ChiTietXuatLo, Long> {

	List<ChiTietXuatLo> findByChiTietDonThuocChiTietDtId(Long chiTietDtId);
}
