package com.hospital.repository;

import java.util.List;

import com.hospital.entity.LoThuoc;
import org.springframework.data.jpa.repository.JpaRepository;

public interface LoThuocRepository extends JpaRepository<LoThuoc, Long> {

	List<LoThuoc> findByThuocThuocIdOrderByHanSuDungAsc(Long thuocId);
}
