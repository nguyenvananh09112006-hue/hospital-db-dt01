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
		name = "chi_tiet_chi_dinh",
		uniqueConstraints = @UniqueConstraint(columnNames = {"ca_kham_id", "dich_vu_cls_id"})
)
public class ChiTietChiDinh {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "chi_tiet_cd_id")
	private Long chiTietCdId;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "ca_kham_id", nullable = false)
	private CaKham caKham;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "dich_vu_cls_id", nullable = false)
	private DichVuCls dichVuCls;

	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "ktv_id")
	private NhanVien ktv;

	@Column(name = "so_luong", nullable = false)
	private Integer soLuong = 1;

	@Column(name = "don_gia", nullable = false, precision = 12, scale = 2)
	private BigDecimal donGia;

	@Column(name = "ket_qua", columnDefinition = "TEXT")
	private String ketQua;

	@Column(name = "ket_luan", columnDefinition = "TEXT")
	private String ketLuan;

	@Column(name = "trang_thai", nullable = false, length = 20)
	private String trangThai = "CHO_THUC_HIEN";

	@Column(name = "ly_do_huy", length = 255)
	private String lyDoHuy;

	public Long getChiTietCdId() {
		return chiTietCdId;
	}

	public void setChiTietCdId(Long chiTietCdId) {
		this.chiTietCdId = chiTietCdId;
	}

	public CaKham getCaKham() {
		return caKham;
	}

	public void setCaKham(CaKham caKham) {
		this.caKham = caKham;
	}

	public DichVuCls getDichVuCls() {
		return dichVuCls;
	}

	public void setDichVuCls(DichVuCls dichVuCls) {
		this.dichVuCls = dichVuCls;
	}

	public NhanVien getKtv() {
		return ktv;
	}

	public void setKtv(NhanVien ktv) {
		this.ktv = ktv;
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

	public String getKetQua() {
		return ketQua;
	}

	public void setKetQua(String ketQua) {
		this.ketQua = ketQua;
	}

	public String getKetLuan() {
		return ketLuan;
	}

	public void setKetLuan(String ketLuan) {
		this.ketLuan = ketLuan;
	}

	public String getTrangThai() {
		return trangThai;
	}

	public void setTrangThai(String trangThai) {
		this.trangThai = trangThai;
	}

	public String getLyDoHuy() {
		return lyDoHuy;
	}

	public void setLyDoHuy(String lyDoHuy) {
		this.lyDoHuy = lyDoHuy;
	}
}
