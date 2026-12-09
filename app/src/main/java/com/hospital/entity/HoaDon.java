package com.hospital.entity;

import java.math.BigDecimal;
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
@Table(name = "hoa_don")
public class HoaDon {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "hoa_don_id")
	private Long hoaDonId;

	@Column(name = "ma_hoa_don", nullable = false, unique = true, length = 25)
	private String maHoaDon;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "ca_kham_id", nullable = false)
	private CaKham caKham;

	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "thu_ngan_id")
	private NhanVien thuNgan;

	@Column(name = "tien_kham", nullable = false, precision = 12, scale = 2)
	private BigDecimal tienKham = BigDecimal.ZERO;

	@Column(name = "tien_cls", nullable = false, precision = 12, scale = 2)
	private BigDecimal tienCls = BigDecimal.ZERO;

	@Column(name = "tien_thuoc", nullable = false, precision = 12, scale = 2)
	private BigDecimal tienThuoc = BigDecimal.ZERO;

	@Column(name = "bhyt_chi_tra", nullable = false, precision = 12, scale = 2)
	private BigDecimal bhytChiTra = BigDecimal.ZERO;

	@Column(name = "tong_tien", nullable = false, precision = 12, scale = 2)
	private BigDecimal tongTien;

	@Column(name = "trang_thai", nullable = false, length = 20)
	private String trangThai = "CHO_THANH_TOAN";

	@Column(name = "ngay_lap", nullable = false)
	private OffsetDateTime ngayLap = OffsetDateTime.now();

	@Column(name = "ngay_thanh_toan")
	private OffsetDateTime ngayThanhToan;

	@Column(name = "ly_do_huy", length = 255)
	private String lyDoHuy;

	public Long getHoaDonId() {
		return hoaDonId;
	}

	public void setHoaDonId(Long hoaDonId) {
		this.hoaDonId = hoaDonId;
	}

	public String getMaHoaDon() {
		return maHoaDon;
	}

	public void setMaHoaDon(String maHoaDon) {
		this.maHoaDon = maHoaDon;
	}

	public CaKham getCaKham() {
		return caKham;
	}

	public void setCaKham(CaKham caKham) {
		this.caKham = caKham;
	}

	public NhanVien getThuNgan() {
		return thuNgan;
	}

	public void setThuNgan(NhanVien thuNgan) {
		this.thuNgan = thuNgan;
	}

	public BigDecimal getTienKham() {
		return tienKham;
	}

	public void setTienKham(BigDecimal tienKham) {
		this.tienKham = tienKham;
	}

	public BigDecimal getTienCls() {
		return tienCls;
	}

	public void setTienCls(BigDecimal tienCls) {
		this.tienCls = tienCls;
	}

	public BigDecimal getTienThuoc() {
		return tienThuoc;
	}

	public void setTienThuoc(BigDecimal tienThuoc) {
		this.tienThuoc = tienThuoc;
	}

	public BigDecimal getBhytChiTra() {
		return bhytChiTra;
	}

	public void setBhytChiTra(BigDecimal bhytChiTra) {
		this.bhytChiTra = bhytChiTra;
	}

	public BigDecimal getTongTien() {
		return tongTien;
	}

	public void setTongTien(BigDecimal tongTien) {
		this.tongTien = tongTien;
	}

	public String getTrangThai() {
		return trangThai;
	}

	public void setTrangThai(String trangThai) {
		this.trangThai = trangThai;
	}

	public OffsetDateTime getNgayLap() {
		return ngayLap;
	}

	public void setNgayLap(OffsetDateTime ngayLap) {
		this.ngayLap = ngayLap;
	}

	public OffsetDateTime getNgayThanhToan() {
		return ngayThanhToan;
	}

	public void setNgayThanhToan(OffsetDateTime ngayThanhToan) {
		this.ngayThanhToan = ngayThanhToan;
	}

	public String getLyDoHuy() {
		return lyDoHuy;
	}

	public void setLyDoHuy(String lyDoHuy) {
		this.lyDoHuy = lyDoHuy;
	}
}
