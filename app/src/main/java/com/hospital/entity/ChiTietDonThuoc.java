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
		name = "chi_tiet_don_thuoc",
		uniqueConstraints = @UniqueConstraint(columnNames = {"don_thuoc_id", "thuoc_id"})
)
public class ChiTietDonThuoc {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "chi_tiet_dt_id")
	private Long chiTietDtId;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "don_thuoc_id", nullable = false)
	private DonThuoc donThuoc;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "thuoc_id", nullable = false)
	private Thuoc thuoc;

	@Column(name = "so_luong", nullable = false)
	private Integer soLuong;

	@Column(name = "don_gia", nullable = false, precision = 12, scale = 2)
	private BigDecimal donGia;

	@Column(name = "lieu_dung", nullable = false, length = 120)
	private String lieuDung;

	@Column(name = "so_ngay_dung", nullable = false)
	private Integer soNgayDung;

	@Column(name = "cach_dung", nullable = false, length = 120)
	private String cachDung;

	public Long getChiTietDtId() {
		return chiTietDtId;
	}

	public void setChiTietDtId(Long chiTietDtId) {
		this.chiTietDtId = chiTietDtId;
	}

	public DonThuoc getDonThuoc() {
		return donThuoc;
	}

	public void setDonThuoc(DonThuoc donThuoc) {
		this.donThuoc = donThuoc;
	}

	public Thuoc getThuoc() {
		return thuoc;
	}

	public void setThuoc(Thuoc thuoc) {
		this.thuoc = thuoc;
	}

	public Integer getSoLuong() {
		return soLuong;
	}

	public void setSoLuong(Integer soLuong) {
		this.soLuong = soLuong;
	}

	public BigDecimal getDonGia() {
		return donGia;
	}

	public void setDonGia(BigDecimal donGia) {
		this.donGia = donGia;
	}

	public String getLieuDung() {
		return lieuDung;
	}

	public void setLieuDung(String lieuDung) {
		this.lieuDung = lieuDung;
	}

	public Integer getSoNgayDung() {
		return soNgayDung;
	}

	public void setSoNgayDung(Integer soNgayDung) {
		this.soNgayDung = soNgayDung;
	}

	public String getCachDung() {
		return cachDung;
	}

	public void setCachDung(String cachDung) {
		this.cachDung = cachDung;
	}
}
