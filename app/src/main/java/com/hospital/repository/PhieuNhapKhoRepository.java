package com.hospital.repository;

import java.util.Optional;

import com.hospital.entity.PhieuNhapKho;
import org.springframework.data.jpa.repository.JpaRepository;

public interface PhieuNhapKhoRepository extends JpaRepository<PhieuNhapKho, Long> {

	Optional<PhieuNhapKho> findByMaPhieuNhap(String maPhieuNhap);
}
