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
import jakarta.persistence.UniqueConstraint;

@Entity
@Table(
		name = "chi_tiet_xuat_lo",
		uniqueConstraints = @UniqueConstraint(columnNames = {"chi_tiet_dt_id", "lo_thuoc_id"})
)
public class ChiTietXuatLo {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "chi_tiet_xl_id")
	private Long chiTietXlId;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "chi_tiet_dt_id", nullable = false)
	private ChiTietDonThuoc chiTietDonThuoc;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "lo_thuoc_id", nullable = false)
	private LoThuoc loThuoc;

	@Column(name = "so_luong_xuat", nullable = false)
	private Integer soLuongXuat;

	public Long getChiTietXlId() {
		return chiTietXlId;
	}

	public void setChiTietXlId(Long chiTietXlId) {
		this.chiTietXlId = chiTietXlId;
	}

	public ChiTietDonThuoc getChiTietDonThuoc() {
		return chiTietDonThuoc;
	}

	public void setChiTietDonThuoc(ChiTietDonThuoc chiTietDonThuoc) {
		this.chiTietDonThuoc = chiTietDonThuoc;
	}

	public LoThuoc getLoThuoc() {
		return loThuoc;
	}

	public void setLoThuoc(LoThuoc loThuoc) {
		this.loThuoc = loThuoc;
	}

	public Integer getSoLuongXuat() {
		return soLuongXuat;
	}

	public void setSoLuongXuat(Integer soLuongXuat) {
		this.soLuongXuat = soLuongXuat;
	}
}
