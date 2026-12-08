package com.hospital.repository;

import java.util.List;

import com.hospital.entity.ChiTietPhieuNhap;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ChiTietPhieuNhapRepository extends JpaRepository<ChiTietPhieuNhap, Long> {

	List<ChiTietPhieuNhap> findByPhieuNhapKhoPhieuNhapId(Long phieuNhapId);
}
