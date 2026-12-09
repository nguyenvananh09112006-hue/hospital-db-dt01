package com.hospital.repository;

import java.util.List;

import com.hospital.entity.ChiTietDonThuoc;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ChiTietDonThuocRepository extends JpaRepository<ChiTietDonThuoc, Long> {

	List<ChiTietDonThuoc> findByDonThuocDonThuocId(Long donThuocId);
}
