package com.hospital.repository;

import java.util.Optional;

import com.hospital.entity.NhanVien;
import org.springframework.data.jpa.repository.JpaRepository;

public interface NhanVienRepository extends JpaRepository<NhanVien, Long> {

	Optional<NhanVien> findByMaNhanVien(String maNhanVien);
}
