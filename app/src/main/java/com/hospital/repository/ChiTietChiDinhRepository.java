package com.hospital.repository;

import java.util.List;

import com.hospital.entity.ChiTietChiDinh;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ChiTietChiDinhRepository extends JpaRepository<ChiTietChiDinh, Long> {

	List<ChiTietChiDinh> findByCaKhamCaKhamId(Long caKhamId);
}
