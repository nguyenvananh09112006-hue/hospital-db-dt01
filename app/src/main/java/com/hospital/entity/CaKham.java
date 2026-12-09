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
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;

@Entity
@Table(name = "ca_kham")
public class CaKham {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "ca_kham_id")
	private Long caKhamId;

	@Column(name = "ma_ca_kham", nullable = false, unique = true, length = 25)
	private String maCaKham;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "benh_nhan_id", nullable = false)
	private BenhNhan benhNhan;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "bac_si_id", nullable = false)
	private NhanVien bacSi;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "khoa_phong_id", nullable = false)
	private KhoaPhong khoaPhong;

	@OneToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "lich_hen_id", unique = true)
	private LichHen lichHen;

	@Column(name = "thoi_gian_kham", nullable = false)
	private OffsetDateTime thoiGianKham = OffsetDateTime.now();

	@Column(name = "trieu_chung", columnDefinition = "TEXT")
	private String trieuChung;

	@Column(name = "chan_doan", columnDefinition = "TEXT")
	private String chanDoan;

	@Column(name = "huong_dieu_tri", columnDefinition = "TEXT")
	private String huongDieuTri;

	@Column(name = "tien_kham", nullable = false, precision = 12, scale = 2)
	private BigDecimal tienKham = BigDecimal.ZERO;

	@Column(name = "trang_thai", nullable = false, length = 20)
	private String trangThai = "CHO_KHAM";

	@Column(name = "ly_do_huy", length = 255)
	private String lyDoHuy;

	public Long getCaKhamId() {
		return caKhamId;
	}

	public void setCaKhamId(Long caKhamId) {
		this.caKhamId = caKhamId;
	}

	public String getMaCaKham() {
		return maCaKham;
	}

	public void setMaCaKham(String maCaKham) {
		this.maCaKham = maCaKham;
	}

	public BenhNhan getBenhNhan() {
		return benhNhan;
	}

	public void setBenhNhan(BenhNhan benhNhan) {
		this.benhNhan = benhNhan;
	}

	public NhanVien getBacSi() {
		return bacSi;
	}

	public void setBacSi(NhanVien bacSi) {
		this.bacSi = bacSi;
	}

	public KhoaPhong getKhoaPhong() {
		return khoaPhong;
	}

	public void setKhoaPhong(KhoaPhong khoaPhong) {
		this.khoaPhong = khoaPhong;
	}

	public LichHen getLichHen() {
		return lichHen;
	}

	public void setLichHen(LichHen lichHen) {
		this.lichHen = lichHen;
	}

	public OffsetDateTime getThoiGianKham() {
		return thoiGianKham;
	}

	public void setThoiGianKham(OffsetDateTime thoiGianKham) {
		this.thoiGianKham = thoiGianKham;
	}

	public String getTrieuChung() {
		return trieuChung;
	}

	public void setTrieuChung(String trieuChung) {
		this.trieuChung = trieuChung;
	}

	public String getChanDoan() {
		return chanDoan;
	}

	public void setChanDoan(String chanDoan) {
		this.chanDoan = chanDoan;
	}

	public String getHuongDieuTri() {
		return huongDieuTri;
	}

	public void setHuongDieuTri(String huongDieuTri) {
		this.huongDieuTri = huongDieuTri;
	}

	public BigDecimal getTienKham() {
		return tienKham;
	}

	public void setTienKham(BigDecimal tienKham) {
		this.tienKham = tienKham;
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
