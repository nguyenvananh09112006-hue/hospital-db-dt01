package com.hospital.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

@Entity
@Table(name = "khoa_phong")
public class KhoaPhong {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "khoa_phong_id")
	private Long khoaPhongId;

	@Column(name = "ma_khoa", nullable = false, unique = true, length = 20)
	private String maKhoa;

	@Column(name = "ten_khoa", nullable = false, length = 120)
	private String tenKhoa;

	@Column(name = "loai_khoa", nullable = false, length = 30)
	private String loaiKhoa;

	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "parent_id")
	private KhoaPhong parent;

	@Column(name = "is_active", nullable = false)
	private Boolean isActive = Boolean.TRUE;

	public Long getKhoaPhongId() {
		return khoaPhongId;
	}

	public void setKhoaPhongId(Long khoaPhongId) {
		this.khoaPhongId = khoaPhongId;
	}

	public String getMaKhoa() {
		return maKhoa;
	}

	public void setMaKhoa(String maKhoa) {
		this.maKhoa = maKhoa;
	}

	public String getTenKhoa() {
		return tenKhoa;
	}

	public void setTenKhoa(String tenKhoa) {
		this.tenKhoa = tenKhoa;
	}

	public String getLoaiKhoa() {
		return loaiKhoa;
	}

	public void setLoaiKhoa(String loaiKhoa) {
		this.loaiKhoa = loaiKhoa;
	}

	public KhoaPhong getParent() {
		return parent;
	}

	public void setParent(KhoaPhong parent) {
		this.parent = parent;
	}

	public Boolean getIsActive() {
		return isActive;
	}

	public void setIsActive(Boolean isActive) {
		this.isActive = isActive;
	}
}
