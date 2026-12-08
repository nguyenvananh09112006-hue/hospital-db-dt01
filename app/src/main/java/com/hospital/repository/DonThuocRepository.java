package com.hospital.repository;

import java.util.List;
import java.util.Optional;

import com.hospital.entity.DonThuoc;
import org.springframework.data.jpa.repository.JpaRepository;

public interface DonThuocRepository extends JpaRepository<DonThuoc, Long> {

	Optional<DonThuoc> findByMaDonThuoc(String maDonThuoc);

	List<DonThuoc> findByCaKhamCaKhamId(Long caKhamId);
}
