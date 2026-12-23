package com.hospital.repository;

import java.util.List;
import java.util.Optional;

import com.hospital.entity.HoaDon;
import org.springframework.data.jpa.repository.JpaRepository;

public interface HoaDonRepository extends JpaRepository<HoaDon, Long> {

	Optional<HoaDon> findByMaHoaDon(String maHoaDon);

	List<HoaDon> findByCaKhamCaKhamId(Long caKhamId);

	Optional<HoaDon> findFirstByCaKhamCaKhamIdAndTrangThaiNotOrderByHoaDonIdDesc(Long caKhamId, String trangThai);
}
