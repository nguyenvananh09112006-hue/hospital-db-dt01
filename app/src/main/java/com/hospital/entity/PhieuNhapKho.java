package com.hospital.entity;

import java.time.OffsetDateTime;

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
@Table(name = "phieu_nhap_kho")
public class PhieuNhapKho {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "phieu_nhap_id")
	private Long phieuNhapId;

	@Column(name = "ma_phieu_nhap", nullable = false, unique = true, length = 25)
	private String maPhieuNhap;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "nha_cung_cap_id", nullable = false)
	private NhaCungCap nhaCungCap;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "nguoi_nhap_id", nullable = false)
	private NhanVien nguoiNhap;

	@Column(name = "ngay_nhap", nullable = false)
	private OffsetDateTime ngayNhap = OffsetDateTime.now();

	@Column(name = "ghi_chu", columnDefinition = "TEXT")
	private String ghiChu;

	public Long getPhieuNhapId() {
		return phieuNhapId;
	}

	public void setPhieuNhapId(Long phieuNhapId) {
		this.phieuNhapId = phieuNhapId;
	}

	public String getMaPhieuNhap() {
		return maPhieuNhap;
	}

	public void setMaPhieuNhap(String maPhieuNhap) {
		this.maPhieuNhap = maPhieuNhap;
	}

	public NhaCungCap getNhaCungCap() {
		return nhaCungCap;
	}

	public void setNhaCungCap(NhaCungCap nhaCungCap) {
		this.nhaCungCap = nhaCungCap;
	}

	public NhanVien getNguoiNhap() {
		return nguoiNhap;
	}

	public void setNguoiNhap(NhanVien nguoiNhap) {
		this.nguoiNhap = nguoiNhap;
	}

	public OffsetDateTime getNgayNhap() {
		return ngayNhap;
	}

	public void setNgayNhap(OffsetDateTime ngayNhap) {
		this.ngayNhap = ngayNhap;
	}

	public String getGhiChu() {
		return ghiChu;
	}

	public void setGhiChu(String ghiChu) {
		this.ghiChu = ghiChu;
	}
}
