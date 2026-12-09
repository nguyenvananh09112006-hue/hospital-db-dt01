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
@Table(name = "nhan_vien")
public class NhanVien {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "nhan_vien_id")
	private Long nhanVienId;

	@Column(name = "ma_nhan_vien", nullable = false, unique = true, length = 20)
	private String maNhanVien;

	@Column(name = "ho_ten", nullable = false, length = 120)
	private String hoTen;

	@Column(name = "so_dien_thoai", length = 15)
	private String soDienThoai;

	@Column(name = "email", length = 120)
	private String email;

	@Column(name = "chuc_danh", nullable = false, length = 50)
	private String chucDanh;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "khoa_phong_id", nullable = false)
	private KhoaPhong khoaPhong;

	@Column(name = "is_active", nullable = false)
	private Boolean isActive = Boolean.TRUE;

	public Long getNhanVienId() {
		return nhanVienId;
	}

	public void setNhanVienId(Long nhanVienId) {
		this.nhanVienId = nhanVienId;
	}

	public String getMaNhanVien() {
		return maNhanVien;
	}

	public void setMaNhanVien(String maNhanVien) {
		this.maNhanVien = maNhanVien;
	}

	public String getHoTen() {
		return hoTen;
	}

	public void setHoTen(String hoTen) {
		this.hoTen = hoTen;
	}

	public String getSoDienThoai() {
		return soDienThoai;
	}

	public void setSoDienThoai(String soDienThoai) {
		this.soDienThoai = soDienThoai;
	}

	public String getEmail() {
		return email;
	}

	public void setEmail(String email) {
		this.email = email;
	}

	public String getChucDanh() {
		return chucDanh;
	}

	public void setChucDanh(String chucDanh) {
		this.chucDanh = chucDanh;
	}

	public KhoaPhong getKhoaPhong() {
		return khoaPhong;
	}

	public void setKhoaPhong(KhoaPhong khoaPhong) {
		this.khoaPhong = khoaPhong;
	}

	public Boolean getIsActive() {
		return isActive;
	}

	public void setIsActive(Boolean isActive) {
		this.isActive = isActive;
	}
}
