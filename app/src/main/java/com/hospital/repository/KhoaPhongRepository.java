package com.hospital.repository;

import java.util.Optional;

import com.hospital.entity.KhoaPhong;
import org.springframework.data.jpa.repository.JpaRepository;

public interface KhoaPhongRepository extends JpaRepository<KhoaPhong, Long> {

	Optional<KhoaPhong> findByMaKhoa(String maKhoa);
}
