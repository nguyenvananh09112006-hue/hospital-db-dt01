package com.hospital.entity;

import java.time.LocalDate;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;

@Entity
@Table(
		name = "lich_truc",
		uniqueConstraints = @UniqueConstraint(columnNames = {"nhan_vien_id", "ngay_truc", "ca_truc"})
)
public class LichTruc {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "lich_truc_id")
	private Long lichTrucId;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "nhan_vien_id", nullable = false)
	private NhanVien nhanVien;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "khoa_phong_id", nullable = false)
	private KhoaPhong khoaPhong;

	@Column(name = "ngay_truc", nullable = false)
	private LocalDate ngayTruc;

	@Column(name = "ca_truc", nullable = false, length = 20)
	private String caTruc;

	@Column(name = "phong_kham", length = 50)
	private String phongKham;

	public Long getLichTrucId() {
		return lichTrucId;
	}

	public void setLichTrucId(Long lichTrucId) {
		this.lichTrucId = lichTrucId;
	}

	public NhanVien getNhanVien() {
		return nhanVien;
	}

	public void setNhanVien(NhanVien nhanVien) {
		this.nhanVien = nhanVien;
	}

	public KhoaPhong getKhoaPhong() {
		return khoaPhong;
	}

	public void setKhoaPhong(KhoaPhong khoaPhong) {
		this.khoaPhong = khoaPhong;
	}

	public LocalDate getNgayTruc() {
		return ngayTruc;
	}

	public void setNgayTruc(LocalDate ngayTruc) {
		this.ngayTruc = ngayTruc;
	}

	public String getCaTruc() {
		return caTruc;
	}

	public void setCaTruc(String caTruc) {
		this.caTruc = caTruc;
	}

	public String getPhongKham() {
		return phongKham;
	}

	public void setPhongKham(String phongKham) {
		this.phongKham = phongKham;
	}
}
