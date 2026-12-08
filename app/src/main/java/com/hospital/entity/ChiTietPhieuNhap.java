package com.hospital.entity;

import java.math.BigDecimal;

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
		name = "chi_tiet_phieu_nhap",
		uniqueConstraints = @UniqueConstraint(columnNames = {"phieu_nhap_id", "lo_thuoc_id"})
)
public class ChiTietPhieuNhap {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "chi_tiet_phieu_nhap_id")
	private Long chiTietPhieuNhapId;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "phieu_nhap_id", nullable = false)
	private PhieuNhapKho phieuNhapKho;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "lo_thuoc_id", nullable = false)
	private LoThuoc loThuoc;

	@Column(name = "so_luong_nhap", nullable = false)
	private Integer soLuongNhap;

	@Column(name = "gia_nhap", nullable = false, precision = 12, scale = 2)
	private BigDecimal giaNhap;

	public Long getChiTietPhieuNhapId() {
		return chiTietPhieuNhapId;
	}

	public void setChiTietPhieuNhapId(Long chiTietPhieuNhapId) {
		this.chiTietPhieuNhapId = chiTietPhieuNhapId;
	}

	public PhieuNhapKho getPhieuNhapKho() {
		return phieuNhapKho;
	}

	public void setPhieuNhapKho(PhieuNhapKho phieuNhapKho) {
		this.phieuNhapKho = phieuNhapKho;
	}

	public LoThuoc getLoThuoc() {
		return loThuoc;
	}

	public void setLoThuoc(LoThuoc loThuoc) {
		this.loThuoc = loThuoc;
	}

	public Integer getSoLuongNhap() {
		return soLuongNhap;
	}

	public void setSoLuongNhap(Integer soLuongNhap) {
		this.soLuongNhap = soLuongNhap;
	}

	public BigDecimal getGiaNhap() {
		return giaNhap;
	}

	public void setGiaNhap(BigDecimal giaNhap) {
		this.giaNhap = giaNhap;
	}
}
