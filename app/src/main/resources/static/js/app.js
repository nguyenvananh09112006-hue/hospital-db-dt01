(() => {
	"use strict";

	const AUTH_KEY = "hongngoc_jwt_auth";
	const THEME_KEY = "hongngoc_theme";
	const FONT_KEY = "hongngoc_font_scale";
	const vndFmt = new Intl.NumberFormat("vi-VN", { maximumFractionDigits: 0 });
	const numFmt = new Intl.NumberFormat("vi-VN");

	const NAV_TITLES = {
		overview: "Tổng quan & Biểu đồ",
		clinical: "Lịch hẹn, Khám & Hóa đơn",
		prescriptions: "Quản lý đơn thuốc",
		inventory: "Kho thuốc (FEFO)",
		audit: "Nhật ký thay đổi",
		backend: "Truy vấn & Phân quyền"
	};

	const DEMO_ACCOUNTS = [
		{ username: "admin", hoTen: "Nguyễn Văn Minh", maVaiTro: "ADMIN", dbRole: "role_admin", id: 1 },
		{ username: "bacsi.noi", hoTen: "BS. Trần Thị Lan", maVaiTro: "BAC_SI", dbRole: "role_doctor", id: 2 },
		{ username: "bacsi.ngoai", hoTen: "BS. Lê Quang Huy", maVaiTro: "BAC_SI", dbRole: "role_doctor", id: 3 },
		{ username: "duocsi", hoTen: "DS. Đỗ Văn Kiên", maVaiTro: "DUOC_SI", dbRole: "role_pharmacist", id: 5 },
		{ username: "ktv.xetnghiem", hoTen: "KTV. Vũ Thị Mai", maVaiTro: "KTV", dbRole: "role_technician", id: 6 },
		{ username: "tiepdon", hoTen: "Bùi Ngọc Anh", maVaiTro: "HANH_CHINH", dbRole: "role_receptionist", id: 8 },
		{ username: "thungan", hoTen: "Phạm Thị Thu Ngân", maVaiTro: "HANH_CHINH", dbRole: "role_receptionist", id: 9 }
	];

	const SQL_CATALOG = [
		{
			code: "Q18",
			technique: "GROUP BY ROLLUP",
			title: "Doanh thu & BHYT theo Khoa phòng (ROLLUP)",
			author: "TV3 · hoa_don JOIN ca_kham JOIN khoa_phong",
			sql: `SELECT COALESCE(kp.ten_khoa, 'TỔNG CỘNG') AS khoa_phong,
       COUNT(hd.hoa_don_id) AS so_hoa_don,
       SUM(hd.tong_tien + hd.bhyt_chi_tra) AS tong_doanh_thu,
       SUM(hd.bhyt_chi_tra) AS bhyt_chi_tra
FROM hoa_don hd
JOIN ca_kham ck ON ck.ca_kham_id = hd.ca_kham_id
JOIN khoa_phong kp ON kp.khoa_phong_id = ck.khoa_phong_id
WHERE hd.trang_thai = 'DA_THANH_TOAN'
GROUP BY ROLLUP (kp.ten_khoa)
ORDER BY tong_doanh_thu DESC;`,
			columns: ["khoa_phong", "so_hoa_don", "tong_doanh_thu", "bhyt_chi_tra"],
			rows: [
				{ khoa_phong: "TỔNG CỘNG", so_hoa_don: 10240, tong_doanh_thu: "4.860.000.000 ₫", bhyt_chi_tra: "2.916.000.000 ₫" },
				{ khoa_phong: "Khoa Nội tổng quát", so_hoa_don: 3420, tong_doanh_thu: "1.620.000.000 ₫", bhyt_chi_tra: "995.000.000 ₫" },
				{ khoa_phong: "Khoa Ngoại tổng hợp", so_hoa_don: 2680, tong_doanh_thu: "1.390.000.000 ₫", bhyt_chi_tra: "812.000.000 ₫" },
				{ khoa_phong: "Khoa Tim mạch", so_hoa_don: 2190, tong_doanh_thu: "1.110.000.000 ₫", bhyt_chi_tra: "680.000.000 ₫" },
				{ khoa_phong: "Khoa Nhi", so_hoa_don: 1950, tong_doanh_thu: "740.000.000 ₫", bhyt_chi_tra: "429.000.000 ₫" }
			]
		},
		{
			code: "Q19",
			technique: "CTE + Window (LAG)",
			title: "Tăng trưởng doanh thu từng tháng (MoM %)",
			author: "TV3 · CTE + LAG() OVER (ORDER BY thang)",
			sql: `WITH dt_thang AS (
  SELECT date_trunc('month', ngay_thanh_toan) AS thang,
         SUM(tong_tien + bhyt_chi_tra) AS doanh_thu
  FROM hoa_don
  WHERE trang_thai = 'DA_THANH_TOAN'
  GROUP BY 1
)
SELECT to_char(thang, 'MM/YYYY') AS thang,
       doanh_thu,
       ROUND((doanh_thu - LAG(doanh_thu) OVER (ORDER BY thang))
             * 100.0 / NULLIF(LAG(doanh_thu) OVER (ORDER BY thang), 0), 2) AS tang_truong_pct
FROM dt_thang ORDER BY thang;`,
			columns: ["thang", "doanh_thu", "tang_truong_pct"],
			rows: [
				{ thang: "08/2026", doanh_thu: "720.000.000 ₫", tang_truong_pct: "+4.2%" },
				{ thang: "09/2026", doanh_thu: "795.000.000 ₫", tang_truong_pct: "+10.4%" },
				{ thang: "10/2026", doanh_thu: "830.000.000 ₫", tang_truong_pct: "+4.4%" },
				{ thang: "11/2026", doanh_thu: "890.000.000 ₫", tang_truong_pct: "+7.2%" },
				{ thang: "12/2026", doanh_thu: "965.000.000 ₫", tang_truong_pct: "+8.4%" }
			]
		},
		{
			code: "Q14",
			technique: "JOIN ≥ 3 bảng (FEFO)",
			title: "Truy vết lô thuốc xuất kho theo FEFO",
			author: "TV3 · don_thuoc → chi_tiet_don_thuoc → chi_tiet_xuat_lo → lo_thuoc",
			sql: `SELECT dt.ma_don_thuoc, t.ten_thuoc, lt.so_lo, lt.han_su_dung, xl.so_luong_xuat
FROM chi_tiet_xuat_lo xl
JOIN chi_tiet_don_thuoc ct ON ct.chi_tiet_dt_id = xl.chi_tiet_dt_id
JOIN don_thuoc dt ON dt.don_thuoc_id = ct.don_thuoc_id
JOIN lo_thuoc lt ON lt.lo_thuoc_id = xl.lo_thuoc_id
JOIN thuoc t ON t.thuoc_id = lt.thuoc_id
ORDER BY lt.han_su_dung ASC LIMIT 20;`,
			columns: ["ma_don_thuoc", "ten_thuoc", "so_lo", "han_su_dung", "so_luong_xuat"],
			rows: [
				{ ma_don_thuoc: "DT202612-001", ten_thuoc: "Amoxicillin 500mg", so_lo: "AMOX-26-01", han_su_dung: "2027-01-18", so_luong_xuat: 10 },
				{ ma_don_thuoc: "DT202612-002", ten_thuoc: "Paracetamol 500mg", so_lo: "PARA-26-02", han_su_dung: "2027-02-10", so_luong_xuat: 6 }
			]
		},
		{
			code: "Q12",
			technique: "JSONB Path Extraction",
			title: "Lịch sử sửa đơn từ audit_log (fn_lich_su_don)",
			author: "TV2 · audit_log JSONB diff",
			sql: `SELECT * FROM fn_lich_su_don(:p_don_thuoc_id);`,
			columns: ["thoi_gian", "nguoi_sua", "truong", "gia_tri_cu", "gia_tri_moi"],
			rows: [
				{ thoi_gian: "2026-12-23 09:15", nguoi_sua: "bacsi.noi", truong: "so_luong", gia_tri_cu: "2", gia_tri_moi: "4" },
				{ thoi_gian: "2026-12-23 09:16", nguoi_sua: "bacsi.noi", truong: "loi_dan", gia_tri_cu: "Uống sau ăn", gia_tri_moi: "Uống sáng và tối" }
			]
		},
		{
			code: "Q13",
			technique: "GROUP BY + HAVING",
			title: "Thuốc dưới ngưỡng cảnh báo tồn kho khả dụng",
			author: "TV3 · HAVING SUM(so_luong_ton) < nguong_canh_bao",
			sql: `SELECT t.ma_thuoc, t.ten_thuoc,
       COALESCE(SUM(lt.so_luong_ton) FILTER (WHERE lt.han_su_dung > CURRENT_DATE), 0) AS ton_kha_dung,
       t.nguong_canh_bao
FROM thuoc t
LEFT JOIN lo_thuoc lt ON lt.thuoc_id = t.thuoc_id
GROUP BY t.thuoc_id
HAVING COALESCE(SUM(lt.so_luong_ton) FILTER (WHERE lt.han_su_dung > CURRENT_DATE), 0) < t.nguong_canh_bao;`,
			columns: ["ma_thuoc", "ten_thuoc", "ton_kha_dung", "nguong_canh_bao"],
			rows: [
				{ ma_thuoc: "T004", ten_thuoc: "Azithromycin 500mg", ton_kha_dung: 8, nguong_canh_bao: 30 },
				{ ma_thuoc: "T009", ten_thuoc: "Insulin Glargine 100UI", ton_kha_dung: 5, nguong_canh_bao: 20 }
			]
		}
	];

	/* ==================== DATASETS (Demo / Worst / Empty) ==================== */
	const FIXTURES = {
		demo: {
			kpis: [
				{ label: "Tổng doanh thu năm 2026", value: "4,86 tỷ", detail: "+8,4% so với tháng trước · BHYT 60,0%", tone: "kpi-blue" },
				{ label: "Ca khám hoàn thành", value: "10.240", detail: "Trên 10.560 tổng ca khám · 97,0% hoàn tất", tone: "kpi-sky" },
				{ label: "Đơn thuốc điện tử", value: "18 chờ xuất", detail: "8.912 đơn đã xuất FEFO · Khóa sửa BR05", tone: "kpi-amber" },
				{ label: "Cảnh báo kho & hạn dùng", value: "3 dưới ngưỡng", detail: "2 lô hết hạn ≤30 ngày · 42 log JSONB", tone: "kpi-rose" }
			],
			monthlyRevenue: [
				{ label: "T7", total: 680, bhyt: 405, mom: 3.1 },
				{ label: "T8", total: 720, bhyt: 432, mom: 5.9 },
				{ label: "T9", total: 795, bhyt: 478, mom: 10.4 },
				{ label: "T10", total: 830, bhyt: 500, mom: 4.4 },
				{ label: "T11", total: 890, bhyt: 538, mom: 7.2 },
				{ label: "T12", total: 965, bhyt: 582, mom: 8.4 }
			],
			deptRevenue: [
				{ label: "Nội TQ", total: 1620, bhyt: 995 },
				{ label: "Ngoại TH", total: 1390, bhyt: 812 },
				{ label: "Tim mạch", total: 1110, bhyt: 680 },
				{ label: "Khoa Nhi", total: 740, bhyt: 429 },
				{ label: "Tai Mũi Họng", total: 510, bhyt: 295 }
			],
			inventory: [
				{ ma: "T009", ten: "Insulin Glargine 100UI", soLo: "INS-26-01", hsd: "2027-01-12", ton: 5, nguong: 20, status: "LOW" },
				{ ma: "T004", ten: "Azithromycin 500mg", soLo: "AZI-26-03", hsd: "2027-01-20", ton: 8, nguong: 30, status: "LOW" },
				{ ma: "T002", ten: "Amoxicillin 500mg", soLo: "AMOX-26-01", hsd: "2027-01-18", ton: 24, nguong: 25, status: "EXPIRING" },
				{ ma: "T001", ten: "Paracetamol 500mg", soLo: "PARA-26-04", hsd: "2028-05-15", ton: 180, nguong: 50, status: "SAFE" },
				{ ma: "T006", ten: "Omeprazole 20mg", soLo: "OME-26-02", hsd: "2028-02-28", ton: 120, nguong: 40, status: "SAFE" }
			],
			lichHen: [
				{ lichHenId: 101, tenBenhNhan: "Nguyễn Văn An", bacSiId: 2, khoaPhongId: 2, ngayKham: todayIso(), caKham: "SANG", soThuTu: 1, trangThai: "CHO_KHAM" },
				{ lichHenId: 102, tenBenhNhan: "Trần Thị Bình", bacSiId: 2, khoaPhongId: 2, ngayKham: todayIso(), caKham: "SANG", soThuTu: 2, trangThai: "DANG_KHAM" },
				{ lichHenId: 103, tenBenhNhan: "Lê Minh Cường", bacSiId: 3, khoaPhongId: 4, ngayKham: todayIso(), caKham: "CHIEU", soThuTu: 1, trangThai: "HOAN_THANH" }
			],
			hoaDon: {
				hoaDonId: 501,
				maHoaDon: "HD20261223-0001",
				caKhamId: 101,
				tienKham: 150000,
				tienCls: 100000,
				tienThuoc: 100000,
				bhytChiTra: 160000,
				tongTien: 190000,
				trangThai: "CHO_THANH_TOAN"
			},
			prescriptions: [
				{ donThuocId: 201, maDonThuoc: "DT202612-201", caKhamId: 102, trangThai: "CHO_XUAT", loiDan: "Uống sau ăn 30 phút", items: "Amoxicillin 500mg (x10), Paracetamol 500mg (x6)" },
				{ donThuocId: 200, maDonThuoc: "DT202612-200", caKhamId: 103, trangThai: "DA_XUAT", loiDan: "Tái khám sau 7 ngày", items: "Omeprazole 20mg (x14)" }
			],
			audits: [
				{ thoiGian: "2026-12-23 09:15:10", nguoiSua: "bacsi.noi (BS. Trần Thị Lan)", hanhDong: "UPDATE", truong: "so_luong", giaTriCu: "2", giaTriMoi: "4" },
				{ thoiGian: "2026-12-23 09:16:45", nguoiSua: "bacsi.noi (BS. Trần Thị Lan)", hanhDong: "UPDATE", truong: "loi_dan", giaTriCu: "Uống sau ăn sáng", giaTriMoi: "Uống sau ăn sáng và tối" }
			]
		},
		worst: {
			alert: {
				type: "danger",
				code: "409 Conflict · BR03",
				title: "Kiểm thử dữ liệu biên (break-ui)",
				message: "BR03: Không đủ tồn kho khả dụng cho thuốc Amoxicillin + Clavulanic Acid 875mg/125mg (Augmentin) viên nén bao phim giải phóng kéo dài — yêu cầu 12.840 viên, tồn khả dụng chỉ còn 5 viên."
			},
			kpis: [
				{ label: "Tổng doanh thu năm 2026", value: "998,4 tỷ", detail: "+142,8% biên độ cao · BHYT 80,0%", tone: "kpi-blue" },
				{ label: "Ca khám hoàn thành", value: "1.284.950", detail: "Trên 1.290.000 ca khám · Dữ liệu lớn", tone: "kpi-sky" },
				{ label: "Đơn thuốc điện tử", value: "9.999 chờ", detail: "1.200.000 đơn đã xuất FEFO", tone: "kpi-amber" },
				{ label: "Cảnh báo kho & hạn dùng", value: "48 dưới ngưỡng", detail: "19 lô sắp hết hạn · 15.204 log JSONB", tone: "kpi-rose" }
			],
			monthlyRevenue: [
				{ label: "T7", total: 1200, bhyt: 960, mom: 18.5 },
				{ label: "T8", total: 1850, bhyt: 1480, mom: 54.2 },
				{ label: "T9", total: 920, bhyt: 736, mom: -50.3 },
				{ label: "T10", total: 2450, bhyt: 1960, mom: 166.3 },
				{ label: "T11", total: 2890, bhyt: 2312, mom: 18.0 },
				{ label: "T12", total: 3420, bhyt: 2736, mom: 18.3 }
			],
			deptRevenue: [
				{ label: "Tim mạch Can thiệp", total: 3420, bhyt: 2736 },
				{ label: "Ung bướu & Xạ trị", total: 2890, bhyt: 2312 },
				{ label: "Ngoại Thần kinh", total: 2100, bhyt: 1680 }
			],
			inventory: [
				{
					ma: "T-AUG-875-LONG",
					ten: "Amoxicillin + Clavulanic Acid 875mg/125mg (Augmentin) viên nén bao phim giải phóng kéo dài hộp 14 viên",
					soLo: "LO-EU-2026-998877665544",
					hsd: "2027-01-02",
					ton: 5,
					nguong: 500,
					status: "LOW"
				}
			],
			lichHen: [
				{ lichHenId: 999999, tenBenhNhan: "Nguyễn Hoàng Phương Thảo Công Tằng Tôn Nữ Bảo Ngọc Khánh Linh", bacSiId: 2048, khoaPhongId: 11, ngayKham: "2026-12-31", caKham: "CHIEU", soThuTu: 1284, trangThai: "CHO_KHAM" },
				{ lichHenId: 1000000, tenBenhNhan: "Lê Vũ", bacSiId: 2, khoaPhongId: 1, ngayKham: "2026-12-31", caKham: "TOI", soThuTu: 1, trangThai: "DA_HUY" }
			],
			hoaDon: {
				hoaDonId: 999999,
				maHoaDon: "HD20261231-999999-BHYT-NOITRU-DACBIET",
				caKhamId: 999999,
				tienKham: 5000000,
				tienCls: 642450000,
				tienThuoc: 637500000,
				bhytChiTra: 1023960000,
				tongTien: 260990000,
				trangThai: "DA_THANH_TOAN"
			},
			prescriptions: [
				{ donThuocId: 99999, maDonThuoc: "DT20261231-99999-DACBIET", caKhamId: 999999, trangThai: "CHO_XUAT", loiDan: "Uống sau bữa ăn sáng và tối 30 phút với ít nhất 200ml nước ấm; ngưng thuốc và tái khám ngay nếu xuất hiện phát ban.", items: "Amoxicillin + Clavulanic Acid 875mg/125mg viên nén bao phim giải phóng kéo dài (x12.840)" }
			],
			audits: [
				{ thoiGian: "2026-12-31 23:59:59", nguoiSua: "bs.nguyen.hoang.phuong.thao@benhvien-hongngoc.vn", hanhDong: "UPDATE", truong: "loi_dan", giaTriCu: "Uống sau ăn 30 phút", giaTriMoi: "Uống sau bữa ăn sáng và tối 30 phút với ít nhất 200ml nước ấm; ngưng thuốc và tái khám ngay nếu có dấu hiệu bất thường." }
			]
		},
		empty: {
			kpis: [
				{ label: "Tổng doanh thu năm 2026", value: "0 ₫", detail: "Chưa có hóa đơn thanh toán", tone: "kpi-blue" },
				{ label: "Ca khám hoàn thành", value: "0", detail: "Chưa có ca khám", tone: "kpi-sky" },
				{ label: "Đơn thuốc điện tử", value: "0 chờ xuất", detail: "0 đơn đã xuất", tone: "kpi-amber" },
				{ label: "Cảnh báo kho & hạn dùng", value: "0 cảnh báo", detail: "0 bản ghi kiểm toán", tone: "kpi-rose" }
			],
			monthlyRevenue: [],
			deptRevenue: [],
			inventory: [],
			lichHen: [],
			hoaDon: null,
			prescriptions: [],
			audits: []
		}
	};

	/* ==================== STATE ==================== */
	const state = {
		activeNav: "overview",
		mode: getInitialMode(),
		revMode: "monthly",
		stockMode: "alerts",
		rxFilter: "ALL",
		invFilter: "ALL",
		invSearch: "",
		auditSearch: "",
		selectedSqlCode: "Q18",
		activeInvoiceId: null,
		draftItems: [],
		traces: [],
		liveLichHen: [],
		livePrescriptions: [],
		liveAudits: [],
		liveXuatKho: [],
		jwtAuth: loadJson(AUTH_KEY),
		demoUser: DEMO_ACCOUNTS[0]
	};

	function getInitialMode() {
		const p = new URLSearchParams(window.location.search).get("mode");
		return ["demo", "real", "worst", "empty"].includes(p) ? p : "demo";
	}

	function loadJson(key) {
		try {
			const raw = sessionStorage.getItem(key);
			return raw ? JSON.parse(raw) : null;
		} catch {
			return null;
		}
	}

	function todayIso() {
		return new Date().toISOString().slice(0, 10);
	}

	function esc(v) {
		if (v === null || v === undefined) return "";
		return String(v)
			.replace(/&/g, "&amp;")
			.replace(/</g, "&lt;")
			.replace(/>/g, "&gt;")
			.replace(/"/g, "&quot;")
			.replace(/'/g, "&#39;");
	}

	function formatVnd(amount) {
		const n = Number(amount ?? 0);
		return Number.isNaN(n) ? "0 ₫" : `${vndFmt.format(n)} ₫`;
	}

	function statusBadge(st) {
		const map = {
			CHO_KHAM: "badge-info",
			DANG_KHAM: "badge-warning",
			HOAN_THANH: "badge-success",
			CHO_XUAT: "badge-warning",
			DA_XUAT: "badge-success",
			CHO_THANH_TOAN: "badge-warning",
			DA_THANH_TOAN: "badge-success",
			DA_HUY: "badge-danger",
			LOW: "badge-danger",
			EXPIRING: "badge-warning",
			SAFE: "badge-success"
		};
		const labelMap = { LOW: "Dưới ngưỡng", EXPIRING: "Sắp hết hạn", SAFE: "An toàn" };
		return `<span class="badge ${map[st] || "badge-neutral"}">${esc(labelMap[st] || st)}</span>`;
	}

	function activeUserInfo() {
		if (state.jwtAuth?.accessToken) {
			return {
				hoTen: state.jwtAuth.hoTen || state.jwtAuth.tenDangNhap,
				dbRole: state.jwtAuth.dbRoleName || state.jwtAuth.maVaiTro,
				maVaiTro: state.jwtAuth.maVaiTro,
				isLive: true
			};
		}
		return {
			hoTen: state.demoUser.hoTen,
			dbRole: state.demoUser.dbRole,
			maVaiTro: state.demoUser.maVaiTro,
			isLive: false
		};
	}

	/* ==================== LIVE API FETCH + TRACE ==================== */
	async function apiFetch(path, options = {}) {
		const method = (options.method || "GET").toUpperCase();
		const started = performance.now();
		const headers = {
			Accept: "application/json",
			...(options.body ? { "Content-Type": "application/json" } : {}),
			...(state.jwtAuth?.accessToken ? { Authorization: `Bearer ${state.jwtAuth.accessToken}` } : {}),
			...(options.headers || {})
		};

		let status = 0;
		let payload = null;
		try {
			const res = await fetch(path, { ...options, headers });
			status = res.status;
			try {
				payload = await res.json();
			} catch {
				payload = null;
			}
			const ms = Math.round(performance.now() - started);
			pushTrace({ method, path, status, ms, payload });

			if (!res.ok) {
				const err = new Error(payload?.message || `Yêu cầu thất bại (HTTP ${status})`);
				err.status = status;
				err.payload = payload;
				throw err;
			}
			return payload;
		} catch (err) {
			if (status === 0) {
				pushTrace({ method, path, status: 0, ms: Math.round(performance.now() - started), payload: { error: err.message } });
			}
			throw err;
		}
	}

	function pushTrace(entry) {
		state.traces = [{ ...entry, time: new Date().toLocaleTimeString("vi-VN") }, ...state.traces].slice(0, 25);
		renderTraces();
	}

	/* ==================== FEEDBACK & ALERTS ==================== */
	function showAlert({ type = "danger", code = "", title = "Thông báo", message = "" }) {
		const wrap = document.getElementById("global-alert-wrap");
		const box = document.getElementById("global-alert");
		box.className = `alert-banner ${type === "success" ? "alert-success" : "alert-danger"}`;
		document.getElementById("global-alert-title").textContent = title;
		document.getElementById("global-alert-msg").textContent = message;
		const codeEl = document.getElementById("global-alert-code");
		if (code) {
			codeEl.textContent = code;
			codeEl.className = `badge ${type === "success" ? "badge-success" : "badge-danger"}`;
			codeEl.classList.remove("hidden");
		} else {
			codeEl.classList.add("hidden");
		}
		wrap.classList.remove("hidden");
	}

	function hideAlert() {
		document.getElementById("global-alert-wrap").classList.add("hidden");
	}

	function showFb(id, msg, isErr = false) {
		const el = document.getElementById(id);
		if (!el) return;
		el.className = `inline-fb ${isErr ? "is-err" : "is-ok"}`;
		el.textContent = msg;
		el.classList.remove("hidden");
	}

	function handleErr(fbId, err) {
		const code = err.status ? `HTTP ${err.status}` : "Lỗi mạng";
		const title =
			err.status === 409 ? "Vi phạm quy tắc nghiệp vụ (409 Conflict)" :
			err.status === 403 ? "Bị chặn bởi phân quyền RBAC (403 Forbidden)" :
			err.status === 401 ? "Cần đăng nhập JWT thật (401 Unauthorized)" :
			"Không thể xử lý yêu cầu";
		showFb(fbId, `${code}: ${err.message}`, true);
		showAlert({ type: "danger", code, title, message: err.message });
	}

	/* ==================== RENDER: OVERVIEW & CHARTS ==================== */
	function getActiveFixture() {
		return state.mode === "real" ? FIXTURES.demo : FIXTURES[state.mode];
	}

	function renderOverview() {
		const fx = getActiveFixture();
		const kpiGrid = document.getElementById("kpi-grid");
		kpiGrid.innerHTML = fx.kpis.map((k, idx) => `
			<section class="kpi-card" style="animation-delay:${idx * 35}ms">
				<p class="kpi-label">${esc(k.label)}</p>
				<p class="kpi-value tabular-nums ${k.tone}">${esc(k.value)}</p>
				<p class="kpi-detail tabular-nums">${esc(k.detail)}</p>
			</section>
		`).join("");

		renderRevenueChart(fx);
		renderStockMiniChart(fx);

		const auditList = document.getElementById("overview-audit-list");
		const audits = state.mode === "real" ? state.liveAudits : fx.audits;
		if (!audits.length) {
			auditList.innerHTML = `<p class="card-sub">Chưa có bản ghi kiểm toán nào trong chế độ hiện tại.</p>`;
		} else {
			auditList.innerHTML = audits.slice(0, 4).map(a => `
				<div class="audit-entry">
					<div class="audit-entry-head">
						<div><strong class="text-primary-bold">${esc(a.hanhDong)}</strong> · <code>${esc(a.truong)}</code></div>
						<span class="card-sub tabular-nums">${esc(a.thoiGian)}</span>
					</div>
					<p class="card-sub mt-1">${esc(a.nguoiSua)}: <span class="diff-old">${esc(a.giaTriCu)}</span> → <span class="diff-new">${esc(a.giaTriMoi)}</span></p>
				</div>
			`).join("");
		}
	}

	function renderRevenueChart(fx) {
		const box = document.getElementById("revenue-chart-box");
		const isMonthly = state.revMode === "monthly";
		document.getElementById("rev-chart-title").textContent = isMonthly
			? "Biểu đồ Doanh thu, BHYT & Tăng trưởng theo tháng"
			: "Phân bổ Doanh thu theo Khoa phòng (GROUP BY ROLLUP)";
		document.getElementById("rev-chart-sub").textContent = isMonthly
			? "Nguồn truy vấn Q19 (CTE + Window LAG) · Đơn vị triệu VND và % tăng trưởng MoM"
			: "Nguồn truy vấn Q18 (hoa_don JOIN ca_kham JOIN khoa_phong) · Hóa đơn đã thanh toán";
		document.getElementById("legend-mom").classList.toggle("hidden", !isMonthly);

		const rows = isMonthly ? fx.monthlyRevenue : fx.deptRevenue;
		if (!rows.length) {
			box.innerHTML = `<div class="empty-cell">Chưa có dữ liệu biểu đồ doanh thu.</div>`;
			return;
		}

		const w = 680;
		const h = 290;
		const pad = { top: 22, right: 44, bottom: 38, left: 54 };
		const plotW = w - pad.left - pad.right;
		const plotH = h - pad.top - pad.bottom;
		const maxVal = Math.max(...rows.map(r => r.total), 100) * 1.15;
		const step = plotW / rows.length;
		const barW = Math.min(28, step * 0.28);

		const gridLines = [0, 0.25, 0.5, 0.75, 1].map(t => {
			const y = pad.top + plotH * (1 - t);
			const val = Math.round(maxVal * t);
			return `
				<line x1="${pad.left}" y1="${y}" x2="${w - pad.right}" y2="${y}" stroke="var(--border)" stroke-dasharray="3 3" />
				<text x="${pad.left - 8}" y="${y + 4}" text-anchor="end" font-size="11" fill="var(--muted-soft)">${val}tr</text>
			`;
		}).join("");

		const bars = rows.map((r, i) => {
			const cx = pad.left + step * i + step / 2;
			const hTotal = (r.total / maxVal) * plotH;
			const hBhyt = (r.bhyt / maxVal) * plotH;
			const yTotal = pad.top + plotH - hTotal;
			const yBhyt = pad.top + plotH - hBhyt;
			return `
				<g>
					<title>${esc(r.label)}: Tổng ${numFmt.format(r.total)} triệu ₫ · BHYT ${numFmt.format(r.bhyt)} triệu ₫${isMonthly ? ` · MoM ${r.mom}%` : ""}</title>
					<rect x="${cx - barW - 2}" y="${yTotal}" width="${barW}" height="${hTotal}" rx="4" fill="var(--primary)" />
					<rect x="${cx + 2}" y="${yBhyt}" width="${barW}" height="${hBhyt}" rx="4" fill="var(--sky)" />
					<text x="${cx}" y="${h - 14}" text-anchor="middle" font-size="11.5" font-weight="600" fill="var(--muted)">${esc(r.label)}</text>
				</g>
			`;
		}).join("");

		let momPath = "";
		if (isMonthly) {
			const minM = Math.min(...rows.map(r => r.mom), -10);
			const maxM = Math.max(...rows.map(r => r.mom), 20);
			const span = Math.max(maxM - minM, 1);
			const pts = rows.map((r, i) => {
				const x = pad.left + step * i + step / 2;
				const y = pad.top + plotH - ((r.mom - minM) / span) * plotH;
				return { x, y, mom: r.mom };
			});
			const d = pts.map((p, i) => `${i === 0 ? "M" : "L"}${p.x.toFixed(1)},${p.y.toFixed(1)}`).join(" ");
			momPath = `
				<path d="${d}" fill="none" stroke="var(--amber)" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" />
				${pts.map(p => `<circle cx="${p.x}" cy="${p.y}" r="4" fill="var(--amber)" stroke="var(--surface)" stroke-width="1.5" />`).join("")}
			`;
		}

		box.innerHTML = `<svg class="chart-svg" viewBox="0 0 ${w} ${h}" role="img" aria-label="Biểu đồ doanh thu và BHYT">${gridLines}${bars}${momPath}</svg>`;
	}

	function renderStockMiniChart(fx) {
		const box = document.getElementById("stock-chart-box");
		const list = state.stockMode === "alerts"
			? fx.inventory.filter(s => s.status !== "SAFE")
			: fx.inventory;
		if (!list.length) {
			box.innerHTML = `<div class="empty-cell">Không có thuốc cảnh báo tồn kho.</div>`;
			return;
		}
		box.innerHTML = list.slice(0, 6).map(item => {
			const pct = Math.min(100, Math.round((item.ton / Math.max(item.nguong * 2, 1)) * 100));
			const color = item.status === "LOW" ? "var(--rose)" : item.status === "EXPIRING" ? "var(--amber)" : "var(--primary)";
			return `
				<div class="stock-bar-item">
					<div class="stock-bar-head">
						<span class="stock-bar-name" title="${esc(item.ten)}">${esc(item.ten)}</span>
						<span class="tabular-nums" style="color:${color};font-weight:700;white-space:nowrap">${numFmt.format(item.ton)} / ${numFmt.format(item.nguong)}</span>
					</div>
					<div class="stock-bar-track">
						<div class="stock-bar-fill" style="width:${Math.max(pct, 4)}%;background:${color}"></div>
					</div>
				</div>
			`;
		}).join("");
	}

	/* ==================== RENDER: CLINICAL / RX / INVENTORY / AUDIT / BACKEND ==================== */
	function renderLichHen(items) {
		const tbody = document.getElementById("tbody-lich-hen");
		if (!items || !items.length) {
			tbody.innerHTML = `<tr><td colspan="8" class="empty-cell">Chưa có lịch hẹn nào cho ngày đã chọn.</td></tr>`;
			return;
		}
		tbody.innerHTML = items.map(it => `
			<tr>
				<td class="num">#${esc(it.lichHenId)}</td>
				<td title="${esc(it.tenBenhNhan)}">${esc(it.tenBenhNhan || `BN #${it.benhNhanId}`)}</td>
				<td class="num">${esc(it.bacSiId)}</td>
				<td class="num">${esc(it.khoaPhongId)}</td>
				<td class="tabular-nums">${esc(it.ngayKham)}</td>
				<td>${esc(it.caKham)}</td>
				<td class="num">${esc(it.soThuTu)}</td>
				<td>${statusBadge(it.trangThai)}</td>
			</tr>
		`).join("");
	}

	function renderInvoice(hd) {
		const box = document.getElementById("invoice-box");
		if (!hd) {
			state.activeInvoiceId = null;
			box.classList.add("hidden");
			return;
		}
		state.activeInvoiceId = hd.hoaDonId;
		document.getElementById("inv-code").textContent = hd.maHoaDon || `HD#${hd.hoaDonId}`;
		document.getElementById("inv-sub").textContent = `Hóa đơn #${hd.hoaDonId} · Ca khám #${hd.caKhamId}`;
		const badge = document.getElementById("inv-badge");
		badge.outerHTML = `<span id="inv-badge" class="badge ${hd.trangThai === "DA_THANH_TOAN" ? "badge-success" : "badge-warning"}">${esc(hd.trangThai)}</span>`;
		document.getElementById("inv-kham").textContent = formatVnd(hd.tienKham);
		document.getElementById("inv-cls").textContent = formatVnd(hd.tienCls);
		document.getElementById("inv-thuoc").textContent = formatVnd(hd.tienThuoc);
		document.getElementById("inv-bhyt").textContent = `-${formatVnd(hd.bhytChiTra)}`;
		document.getElementById("inv-tong").textContent = formatVnd(hd.tongTien);
		box.classList.remove("hidden");
	}

	function renderDraftItems() {
		document.getElementById("draft-count").textContent = String(state.draftItems.length);
		const list = document.getElementById("draft-list");
		if (!state.draftItems.length) {
			list.innerHTML = `<p class="card-sub">Chưa thêm dòng thuốc nào — khi bấm Gửi đơn hệ thống sẽ lấy trực tiếp thuốc đang nhập ở trên.</p>`;
			return;
		}
		list.innerHTML = state.draftItems.map((it, idx) => `
			<div class="draft-item">
				<div class="min-w-0">
					<strong>Thuốc #${esc(it.thuocId)}</strong> · SL: <strong class="tabular-nums">${esc(it.soLuong)}</strong>
					<div class="card-sub">${esc(it.lieuDung)} (${esc(it.soNgayDung)} ngày · ${esc(it.cachDung)})</div>
				</div>
				<button type="button" class="icon-btn" data-remove-draft="${idx}" aria-label="Xóa thuốc khỏi giỏ">
					<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="18" y1="6" x2="6" y2="18" /><line x1="6" y1="6" x2="18" y2="18" /></svg>
				</button>
			</div>
		`).join("");
		list.querySelectorAll("[data-remove-draft]").forEach(btn => {
			btn.addEventListener("click", () => {
				state.draftItems.splice(Number(btn.getAttribute("data-remove-draft")), 1);
				renderDraftItems();
			});
		});
	}

	function renderPrescriptionsList() {
		const source = state.mode === "real" ? state.livePrescriptions : FIXTURES[state.mode].prescriptions;
		const filtered = source.filter(p => state.rxFilter === "ALL" || p.trangThai === state.rxFilter);
		const box = document.getElementById("rx-cards-list");
		if (!filtered.length) {
			box.innerHTML = `<p class="card-sub">Chưa có đơn thuốc nào khớp bộ lọc.</p>`;
			return;
		}
		box.innerHTML = filtered.map(p => `
			<div class="rx-card">
				<div class="card-head-row-tight">
					<strong class="tabular-nums">${esc(p.maDonThuoc)} (#${esc(p.donThuocId)})</strong>
					${statusBadge(p.trangThai)}
				</div>
				<p class="card-sub">Ca khám #${esc(p.caKhamId)} · ${esc(p.items || "")}</p>
				<p class="text-sm">${esc(p.loiDan || "")}</p>
				<div class="form-foot">
					<button type="button" class="btn btn-outline btn-sm" data-fill-edit-rx="${esc(p.donThuocId)}">Sửa đơn</button>
					<button type="button" class="btn btn-outline btn-sm" data-jump-xk="${esc(p.donThuocId)}">Xuất FEFO</button>
					<button type="button" class="btn btn-outline btn-sm" data-jump-audit="${esc(p.donThuocId)}">Xem Audit</button>
				</div>
			</div>
		`).join("");

		box.querySelectorAll("[data-fill-edit-rx]").forEach(b => b.addEventListener("click", () => {
			document.getElementById("edit-rx-id").value = b.getAttribute("data-fill-edit-rx");
			document.getElementById("edit-rx-note").focus();
		}));
		box.querySelectorAll("[data-jump-xk]").forEach(b => b.addEventListener("click", () => {
			document.getElementById("xk-don-id").value = b.getAttribute("data-jump-xk");
			switchNav("inventory");
		}));
		box.querySelectorAll("[data-jump-audit]").forEach(b => b.addEventListener("click", () => {
			document.getElementById("audit-don-id").value = b.getAttribute("data-jump-audit");
			switchNav("audit");
		}));
	}

	function renderInventory() {
		const tbody = document.getElementById("tbody-inventory");
		let rows = state.mode === "real" && state.liveXuatKho.length
			? state.liveXuatKho.map(x => ({ ma: `#${x.thuocId || ""}`, ten: x.tenThuoc, soLo: x.soLo, hsd: x.hanSuDung, ton: x.soLuongXuat, nguong: "—", status: "DA_XUAT" }))
			: (state.mode === "real" ? [] : FIXTURES[state.mode].inventory);

		rows = rows.filter(r => {
			if (state.invFilter !== "ALL" && r.status !== state.invFilter) return false;
			if (state.invSearch.trim()) {
				const q = state.invSearch.trim().toLowerCase();
				return `${r.ma} ${r.ten} ${r.soLo}`.toLowerCase().includes(q);
			}
			return true;
		});

		if (!rows.length) {
			tbody.innerHTML = `<tr><td colspan="6" class="empty-cell">Chưa có dữ liệu lô thuốc khớp bộ lọc.</td></tr>`;
			return;
		}
		tbody.innerHTML = rows.map(r => `
			<tr>
				<td title="${esc(r.ten)}"><strong>${esc(r.ten)}</strong><div class="card-sub">${esc(r.ma)}</div></td>
				<td class="tabular-nums">${esc(r.soLo)}</td>
				<td class="tabular-nums">${esc(r.hsd)}</td>
				<td class="num">${esc(typeof r.ton === "number" ? numFmt.format(r.ton) : r.ton)}</td>
				<td class="num">${esc(r.nguong)}</td>
				<td>${statusBadge(r.status)}</td>
			</tr>
		`).join("");
	}

	function renderAuditView() {
		const user = activeUserInfo();
		const isAdmin = user.maVaiTro === "ADMIN" || user.dbRole === "role_admin";
		const forbiddenCard = document.getElementById("audit-forbidden-card");
		const mainCard = document.getElementById("audit-main-card");

		if (state.mode !== "real" && !isAdmin) {
			document.getElementById("forbidden-role-name").textContent = user.dbRole;
			forbiddenCard.classList.remove("hidden");
			mainCard.classList.add("hidden");
			return;
		}

		forbiddenCard.classList.add("hidden");
		mainCard.classList.remove("hidden");

		const source = state.mode === "real" ? state.liveAudits : FIXTURES[state.mode].audits;
		const filtered = source.filter(a => {
			if (!state.auditSearch.trim()) return true;
			const q = state.auditSearch.trim().toLowerCase();
			return `${a.nguoiSua} ${a.truong} ${a.giaTriCu} ${a.giaTriMoi}`.toLowerCase().includes(q);
		});

		const box = document.getElementById("audit-entries");
		if (!filtered.length) {
			box.innerHTML = `<div class="empty-cell">Chưa có bản ghi lịch sử chỉnh sửa nào. Nhập ID đơn thuốc và nhấn <strong>Gọi fn_lich_su_don</strong>.</div>`;
			return;
		}
		box.innerHTML = filtered.map((a, i) => `
			<div class="audit-entry">
				<div class="audit-entry-head">
					<div>
						<span class="card-sub tabular-nums">#${i + 1}</span>
						<strong class="text-primary-bold"> ${esc(a.hanhDong)}</strong>
						<span class="card-sub"> · Thực hiện bởi <strong>${esc(a.nguoiSua)}</strong></span>
					</div>
					<span class="card-sub tabular-nums">${esc(a.thoiGian)}</span>
				</div>
				<table class="audit-diff-table">
					<thead>
						<tr><th>Trường thay đổi</th><th>Giá trị cũ (old)</th><th>Giá trị mới (new)</th></tr>
					</thead>
					<tbody>
						<tr>
							<td><code>${esc(a.truong)}</code></td>
							<td class="diff-old">${esc(a.giaTriCu)}</td>
							<td class="diff-new">${esc(a.giaTriMoi)}</td>
						</tr>
					</tbody>
				</table>
			</div>
		`).join("");
	}

	function renderBackendView() {
		const user = activeUserInfo();
		document.getElementById("backend-role-indicator").textContent = `Phiên hiện tại: ${user.dbRole}${user.isLive ? " (JWT thật)" : " (Demo)"}`;

		const grid = document.getElementById("role-cards-grid");
		grid.innerHTML = DEMO_ACCOUNTS.map(acc => {
			const active = !user.isLive && state.demoUser.username === acc.username;
			return `
				<button type="button" class="role-card ${active ? "is-active" : ""}" data-pick-demo-role="${esc(acc.username)}">
					<div class="role-card-user">${esc(acc.username)}</div>
					<div class="role-card-name">${esc(acc.hoTen)}</div>
					<div class="role-card-db">${esc(acc.dbRole)}</div>
				</button>
			`;
		}).join("");

		grid.querySelectorAll("[data-pick-demo-role]").forEach(btn => {
			btn.addEventListener("click", () => selectDemoRole(btn.getAttribute("data-pick-demo-role")));
		});

		const strip = document.getElementById("sql-chip-strip");
		strip.innerHTML = SQL_CATALOG.map(q => `
			<button type="button" class="sql-chip ${q.code === state.selectedSqlCode ? "is-active" : ""}" data-sql-code="${esc(q.code)}">
				<strong>${esc(q.code)}</strong>${esc(q.technique)}
			</button>
		`).join("");
		strip.querySelectorAll("[data-sql-code]").forEach(btn => {
			btn.addEventListener("click", () => {
				state.selectedSqlCode = btn.getAttribute("data-sql-code");
				renderBackendView();
			});
		});

		const q = SQL_CATALOG.find(x => x.code === state.selectedSqlCode) || SQL_CATALOG[0];
		document.getElementById("sql-btn-code").textContent = q.code;
		document.getElementById("sql-query-title").textContent = `${q.code}. ${q.title}`;
		document.getElementById("sql-query-meta").textContent = q.author;
		document.getElementById("sql-code-pre").textContent = q.sql;
		document.getElementById("sql-row-count").textContent = `${q.rows.length} dòng`;
		document.getElementById("sql-exec-ms").textContent = `${8 + q.rows.length * 2} ms`;
		document.getElementById("sql-res-head").innerHTML = `<tr>${q.columns.map(c => `<th>${esc(c)}</th>`).join("")}</tr>`;
		document.getElementById("sql-res-body").innerHTML = q.rows.map(r => `<tr>${q.columns.map(c => `<td>${esc(r[c])}</td>`).join("")}</tr>`).join("");

		renderTraces();
	}

	function renderTraces() {
		const list = document.getElementById("api-trace-list");
		if (!list) return;
		if (!state.traces.length) {
			list.innerHTML = `<p class="card-sub">Chưa có request nào được ghi nhận. Thực hiện bất kỳ nghiệp vụ nào để xem HTTP Status &amp; JSON thật từ Spring Boot.</p>`;
			return;
		}
		list.innerHTML = state.traces.map(t => {
			const badgeCls = t.status >= 200 && t.status < 300 ? "badge-success" : t.status === 409 ? "badge-warning" : "badge-danger";
			return `
				<div class="trace-item">
					<div class="trace-head">
						<span><strong>${esc(t.method)}</strong> ${esc(t.path)}</span>
						<span class="inline-actions">
							<span class="badge ${badgeCls}">HTTP ${esc(t.status)}</span>
							<span class="card-sub tabular-nums">${esc(t.ms)} ms · ${esc(t.time)}</span>
						</span>
					</div>
					<pre class="trace-body">${esc(JSON.stringify(t.payload, null, 2))}</pre>
				</div>
			`;
		}).join("");
	}

	/* ==================== NAVIGATION & GLOBAL SYNC ==================== */
	function switchNav(navId) {
		state.activeNav = navId;
		document.getElementById("topbar-title").textContent = NAV_TITLES[navId] || NAV_TITLES.overview;

		document.querySelectorAll("[data-nav]").forEach(btn => {
			const active = btn.getAttribute("data-nav") === navId;
			btn.classList.toggle("is-active", active);
			if (active) btn.setAttribute("aria-current", "page");
			else btn.removeAttribute("aria-current");
		});

		document.querySelectorAll(".view-pane").forEach(pane => {
			const match = pane.id === `view-${navId}`;
			pane.hidden = !match;
			pane.classList.toggle("is-active", match);
			pane.classList.remove("is-entering");
			if (match) {
				void pane.offsetWidth;
				pane.classList.add("is-entering");
			}
		});

		const cta = document.getElementById("btn-topbar-cta");
		if (navId === "prescriptions") {
			cta.textContent = "Xem nhật ký";
			cta.dataset.ctaTarget = "audit";
		} else {
			cta.textContent = "Kê đơn thuốc";
			cta.dataset.ctaTarget = "prescriptions";
		}

		closeDrawer();
		renderAll();
	}

	function syncUserHeader() {
		const u = activeUserInfo();
		document.getElementById("topbar-user-name").textContent = u.hoTen;
		document.getElementById("topbar-user-role").textContent = u.dbRole;
		const tag = document.getElementById("jwt-live-dot");
		tag.textContent = u.isLive ? "JWT thật" : "Demo";
		tag.classList.toggle("is-live", u.isLive);
		document.getElementById("btn-logout-jwt").classList.toggle("hidden", !u.isLive);
	}

	function selectDemoRole(username) {
		const found = DEMO_ACCOUNTS.find(a => a.username === username);
		if (!found) return;
		state.demoUser = found;
		const select = document.getElementById("sidebar-role-select");
		if ([...select.options].some(o => o.value === username)) select.value = username;
		syncUserHeader();
		renderAll();
	}

	function applyMode(mode, updateUrl = true) {
		state.mode = mode;
		document.querySelectorAll("[data-mode]").forEach(b => b.classList.toggle("is-active", b.getAttribute("data-mode") === mode));
		if (updateUrl) {
			const url = new URL(window.location.href);
			if (mode === "demo") url.searchParams.delete("mode");
			else url.searchParams.set("mode", mode);
			window.history.replaceState({}, "", url);
		}
		hideAlert();
		if (mode === "worst" && FIXTURES.worst.alert) showAlert(FIXTURES.worst.alert);
		renderAll();
	}

	function renderAll() {
		syncUserHeader();
		renderOverview();
		renderLichHen(state.mode === "real" ? state.liveLichHen : FIXTURES[state.mode].lichHen);
		renderInvoice(state.mode === "real" ? null : FIXTURES[state.mode].hoaDon);
		renderDraftItems();
		renderPrescriptionsList();
		renderInventory();
		renderAuditView();
		renderBackendView();
	}

	/* ==================== THEME & FONT SCALE & DRAWER ==================== */
	function applyTheme(dark) {
		document.documentElement.classList.toggle("dark", dark);
		document.getElementById("icon-moon").classList.toggle("hidden", dark);
		document.getElementById("icon-sun").classList.toggle("hidden", !dark);
		document.getElementById("theme-label").textContent = dark ? "Nền sáng" : "Nền tối";
		try { localStorage.setItem(THEME_KEY, dark ? "dark" : "light"); } catch {}
	}

	function applyFontScale(scale) {
		document.documentElement.dataset.fontScale = scale;
		document.querySelectorAll("[data-font-btn]").forEach(b => {
			b.classList.toggle("is-active", b.getAttribute("data-font-btn") === scale);
		});
		try { localStorage.setItem(FONT_KEY, scale); } catch {}
	}

	function openDrawer() {
		document.getElementById("app-sidebar").classList.add("is-open");
		document.getElementById("mobile-backdrop").classList.remove("hidden");
	}
	function closeDrawer() {
		document.getElementById("app-sidebar").classList.remove("is-open");
		document.getElementById("mobile-backdrop").classList.add("hidden");
	}

	function openLoginModal() {
		document.getElementById("login-modal").classList.remove("hidden");
		document.getElementById("fb-login").classList.add("hidden");
		document.getElementById("login-user").focus();
	}
	function closeLoginModal() {
		document.getElementById("login-modal").classList.add("hidden");
	}

	async function checkHealth() {
		const pill = document.getElementById("health-pill");
		const txt = document.getElementById("health-text");
		try {
			const res = await apiFetch("/api/health");
			pill.className = "health-pill is-up";
			txt.textContent = res?.data?.status === "UP" ? "PostgreSQL: UP" : "API: Sẵn sàng";
		} catch {
			pill.className = "health-pill is-down";
			txt.textContent = "API ngoại tuyến";
		}
	}

	/* ==================== WIRE EVENTS ==================== */
	function wireEvents() {
		document.querySelectorAll("[data-nav]").forEach(b => b.addEventListener("click", () => switchNav(b.getAttribute("data-nav"))));
		document.querySelectorAll("[data-jump]").forEach(b => b.addEventListener("click", () => switchNav(b.getAttribute("data-jump"))));
		document.getElementById("btn-topbar-cta").addEventListener("click", e => switchNav(e.currentTarget.dataset.ctaTarget || "prescriptions"));

		document.getElementById("btn-open-drawer").addEventListener("click", openDrawer);
		document.getElementById("btn-close-drawer").addEventListener("click", closeDrawer);
		document.getElementById("mobile-backdrop").addEventListener("click", closeDrawer);

		document.getElementById("btn-toggle-theme").addEventListener("click", () => {
			applyTheme(!document.documentElement.classList.contains("dark"));
		});
		document.querySelectorAll("[data-font-btn]").forEach(b => b.addEventListener("click", () => applyFontScale(b.getAttribute("data-font-btn"))));
		document.querySelectorAll("[data-mode]").forEach(b => b.addEventListener("click", () => applyMode(b.getAttribute("data-mode"), true)));

		document.getElementById("sidebar-role-select").addEventListener("change", e => selectDemoRole(e.target.value));
		document.getElementById("btn-switch-admin").addEventListener("click", () => selectDemoRole("admin"));
		document.getElementById("btn-close-alert").addEventListener("click", hideAlert);

		document.getElementById("btn-reset-demo").addEventListener("click", () => {
			state.draftItems = [];
			state.traces = [];
			applyMode("demo", true);
			showAlert({ type: "success", title: "Đã khôi phục dữ liệu mẫu", message: "Hệ thống đã đặt lại giao diện Bệnh Viện Hồng Ngọc về trạng thái chuẩn." });
		});

		// Chart & Filter toggles
		document.querySelectorAll("[data-rev-mode]").forEach(b => b.addEventListener("click", () => {
			state.revMode = b.getAttribute("data-rev-mode");
			document.querySelectorAll("[data-rev-mode]").forEach(x => x.classList.toggle("is-active", x === b));
			renderRevenueChart(getActiveFixture());
		}));
		document.querySelectorAll("[data-stock-mode]").forEach(b => b.addEventListener("click", () => {
			state.stockMode = b.getAttribute("data-stock-mode");
			document.querySelectorAll("[data-stock-mode]").forEach(x => x.classList.toggle("is-active", x === b));
			renderStockMiniChart(getActiveFixture());
		}));
		document.querySelectorAll("[data-rx-filter]").forEach(b => b.addEventListener("click", () => {
			state.rxFilter = b.getAttribute("data-rx-filter");
			document.querySelectorAll("[data-rx-filter]").forEach(x => x.classList.toggle("is-active", x === b));
			renderPrescriptionsList();
		}));
		document.querySelectorAll("[data-inv-filter]").forEach(b => b.addEventListener("click", () => {
			state.invFilter = b.getAttribute("data-inv-filter");
			document.querySelectorAll("[data-inv-filter]").forEach(x => x.classList.toggle("is-active", x === b));
			renderInventory();
		}));
		document.getElementById("inv-search").addEventListener("input", e => { state.invSearch = e.target.value; renderInventory(); });
		document.getElementById("audit-search").addEventListener("input", e => { state.auditSearch = e.target.value; renderAuditView(); });

		// Preset Chips
		document.querySelectorAll("[data-fill-target]").forEach(b => b.addEventListener("click", () => {
			const input = document.getElementById(b.getAttribute("data-fill-target"));
			if (input) input.value = b.getAttribute("data-fill-val");
		}));

		// Login Modal
		document.getElementById("btn-open-login").addEventListener("click", openLoginModal);
		document.getElementById("btn-backend-login").addEventListener("click", openLoginModal);
		document.getElementById("btn-close-login").addEventListener("click", closeLoginModal);
		document.addEventListener("keydown", e => { if (e.key === "Escape") closeLoginModal(); });

		document.getElementById("btn-logout-jwt").addEventListener("click", () => {
			state.jwtAuth = null;
			sessionStorage.removeItem(AUTH_KEY);
			closeLoginModal();
			syncUserHeader();
			showAlert({ type: "success", title: "Đã đăng xuất JWT", message: "Chuyển lại chế độ tài khoản trình diễn." });
		});

		document.getElementById("form-login").addEventListener("submit", async e => {
			e.preventDefault();
			try {
				const res = await apiFetch("/api/auth/login", {
					method: "POST",
					body: JSON.stringify({
						tenDangNhap: document.getElementById("login-user").value.trim(),
						matKhau: document.getElementById("login-pass").value
					})
				});
				state.jwtAuth = res.data;
				sessionStorage.setItem(AUTH_KEY, JSON.stringify(res.data));
				closeLoginModal();
				applyMode("real", true);
				showAlert({
					type: "success",
					code: res.data.dbRoleName,
					title: "Đăng nhập JWT thành công",
					message: `Phiên thật: ${res.data.hoTen} (${res.data.maVaiTro} · ${res.data.dbRoleName}).`
				});
			} catch (err) {
				showFb("fb-login", err.message, true);
			}
		});

		// 1. Đặt lịch hẹn
		document.getElementById("form-dat-lich").addEventListener("submit", async e => {
			e.preventDefault();
			try {
				const res = await apiFetch("/api/lich-hen", {
					method: "POST",
					body: JSON.stringify({
						benhNhanId: Number(document.getElementById("lh-bn").value),
						bacSiId: Number(document.getElementById("lh-bs").value),
						khoaPhongId: Number(document.getElementById("lh-khoa").value),
						ngayKham: document.getElementById("lh-ngay").value,
						caKham: document.getElementById("lh-ca").value,
						soThuTu: Number(document.getElementById("lh-stt").value),
						tienKham: Number(document.getElementById("lh-tien").value || 150000),
						taoCaKham: document.getElementById("lh-tao-ck").checked
					})
				});
				const d = res.data;
				state.liveLichHen = [d, ...state.liveLichHen];
				renderLichHen(state.liveLichHen);
				if (d.caKhamId) {
					document.getElementById("ck-active-id").value = d.caKhamId;
					document.getElementById("rx-ck-id").value = d.caKhamId;
					document.getElementById("hd-ck-id").value = d.caKhamId;
				}
				showFb("fb-dat-lich", `Tạo thành công lịch hẹn #${d.lichHenId}${d.caKhamId ? ` · Ca khám #${d.caKhamId}` : ""}.`);
			} catch (err) {
				handleErr("fb-dat-lich", err);
			}
		});

		async function fetchLichHen(ngay) {
			try {
				const res = await apiFetch(`/api/lich-hen?ngay=${encodeURIComponent(ngay)}`);
				state.liveLichHen = res.data || [];
				renderLichHen(state.liveLichHen);
				showFb("fb-dat-lich", `Đã tải ${state.liveLichHen.length} lịch hẹn ngày ${ngay}.`);
			} catch (err) {
				handleErr("fb-dat-lich", err);
			}
		}
		document.getElementById("btn-load-lich-hen").addEventListener("click", () => fetchLichHen(document.getElementById("lh-ngay").value || todayIso()));
		document.getElementById("btn-filter-lh").addEventListener("click", () => fetchLichHen(document.getElementById("filter-lh-date").value || todayIso()));

		// 2. Ca khám & CLS
		document.getElementById("form-bat-dau").addEventListener("submit", async e => {
			e.preventDefault();
			const id = Number(document.getElementById("ck-active-id").value);
			try {
				const res = await apiFetch(`/api/ca-kham/${id}/bat-dau`, {
					method: "POST",
					body: JSON.stringify({
						trieuChung: document.getElementById("ck-tc").value.trim(),
						chanDoan: document.getElementById("ck-cd-sb").value.trim()
					})
				});
				showFb("fb-ca-kham", `Ca khám #${res.data.caKhamId} đã chuyển sang ${res.data.trangThai}.`);
			} catch (err) { handleErr("fb-ca-kham", err); }
		});

		document.getElementById("form-cls").addEventListener("submit", async e => {
			e.preventDefault();
			const id = Number(document.getElementById("ck-active-id").value);
			try {
				const res = await apiFetch(`/api/ca-kham/${id}/chi-dinh`, {
					method: "POST",
					body: JSON.stringify({
						dichVuClsId: Number(document.getElementById("cls-dv-id").value),
						soLuong: Number(document.getElementById("cls-sl").value || 1)
					})
				});
				showFb("fb-ca-kham", `Đã chỉ định CLS "${res.data.tenDichVu}" (${formatVnd(res.data.donGia)}).`);
			} catch (err) { handleErr("fb-ca-kham", err); }
		});

		document.getElementById("form-ket-thuc").addEventListener("submit", async e => {
			e.preventDefault();
			const id = Number(document.getElementById("ck-active-id").value);
			try {
				const res = await apiFetch(`/api/ca-kham/${id}/ket-thuc`, {
					method: "POST",
					body: JSON.stringify({
						chanDoan: document.getElementById("ck-cd-cuoi").value.trim(),
						huongDieuTri: document.getElementById("ck-hdt").value.trim()
					})
				});
				showFb("fb-ca-kham", `Ca khám #${res.data.caKhamId} đã chuyển sang ${res.data.trangThai}.`);
			} catch (err) { handleErr("fb-ca-kham", err); }
		});

		// 3. Kê đơn & Sửa đơn
		document.getElementById("btn-add-draft").addEventListener("click", () => {
			state.draftItems.push({
				thuocId: Number(document.getElementById("rx-thuoc-id").value),
				soLuong: Number(document.getElementById("rx-qty").value),
				lieuDung: document.getElementById("rx-dosage").value.trim(),
				soNgayDung: Number(document.getElementById("rx-days").value),
				cachDung: document.getElementById("rx-usage").value.trim()
			});
			renderDraftItems();
		});

		document.getElementById("form-ke-don").addEventListener("submit", async e => {
			e.preventDefault();
			const items = state.draftItems.length ? state.draftItems : [{
				thuocId: Number(document.getElementById("rx-thuoc-id").value),
				soLuong: Number(document.getElementById("rx-qty").value),
				lieuDung: document.getElementById("rx-dosage").value.trim(),
				soNgayDung: Number(document.getElementById("rx-days").value),
				cachDung: document.getElementById("rx-usage").value.trim()
			}];
			try {
				const res = await apiFetch("/api/don-thuoc", {
					method: "POST",
					body: JSON.stringify({
						caKhamId: Number(document.getElementById("rx-ck-id").value),
						loiDan: document.getElementById("rx-note").value.trim(),
						danhSachThuoc: items
					})
				});
				const d = res.data;
				state.draftItems = [];
				renderDraftItems();
				state.livePrescriptions = [{
					donThuocId: d.donThuocId,
					maDonThuoc: d.maDonThuoc,
					caKhamId: d.caKhamId,
					trangThai: d.trangThai,
					loiDan: d.loiDan,
					items: (d.chiTiet || []).map(c => `${c.tenThuoc || "Thuốc #" + c.thuocId} (x${c.soLuong})`).join(", ")
				}, ...state.livePrescriptions];
				renderPrescriptionsList();
				document.getElementById("edit-rx-id").value = d.donThuocId;
				document.getElementById("xk-don-id").value = d.donThuocId;
				document.getElementById("audit-don-id").value = d.donThuocId;
				showFb("fb-ke-don", `Đã kê đơn ${d.maDonThuoc} (#${d.donThuocId}) — trạng thái ${d.trangThai}.`);
			} catch (err) { handleErr("fb-ke-don", err); }
		});

		document.getElementById("form-sua-don").addEventListener("submit", async e => {
			e.preventDefault();
			const id = Number(document.getElementById("edit-rx-id").value);
			const tVal = document.getElementById("edit-rx-thuoc").value;
			const sVal = document.getElementById("edit-rx-sl").value;
			const nVal = document.getElementById("edit-rx-note").value.trim();
			try {
				const res = await apiFetch(`/api/don-thuoc/${id}`, {
					method: "PATCH",
					body: JSON.stringify({
						loiDan: nVal || null,
						thuocId: tVal ? Number(tVal) : null,
						soLuongMoi: sVal ? Number(sVal) : null
					})
				});
				showFb("fb-sua-don", `Đã cập nhật đơn #${res.data.donThuocId} và ghi nhận vào audit_log.`);
			} catch (err) { handleErr("fb-sua-don", err); }
		});

		// 4. Xuất kho FEFO
		document.getElementById("form-xuat-kho").addEventListener("submit", async e => {
			e.preventDefault();
			const id = Number(document.getElementById("xk-don-id").value);
			try {
				const res = await apiFetch(`/api/don-thuoc/${id}/xuat-kho`, { method: "POST" });
				state.liveXuatKho = res.data.chiTietXuatLo || [];
				renderInventory();
				showFb("fb-xuat-kho", `Xuất kho FEFO thành công đơn #${res.data.donThuocId} (${res.data.trangThai}).`);
			} catch (err) { handleErr("fb-xuat-kho", err); }
		});

		// 5. Lập hóa đơn & Thanh toán
		document.getElementById("form-lap-hd").addEventListener("submit", async e => {
			e.preventDefault();
			try {
				const res = await apiFetch("/api/hoa-don/lap", {
					method: "POST",
					body: JSON.stringify({ caKhamId: Number(document.getElementById("hd-ck-id").value) })
				});
				renderInvoice(res.data);
				showFb("fb-hoa-don", `Đã lập hóa đơn ${res.data.maHoaDon} — bệnh nhân cần trả ${formatVnd(res.data.tongTien)}.`);
			} catch (err) { handleErr("fb-hoa-don", err); }
		});

		document.getElementById("btn-pay-hd").addEventListener("click", async () => {
			if (!state.activeInvoiceId) return;
			try {
				const res = await apiFetch(`/api/hoa-don/${state.activeInvoiceId}/thanh-toan`, { method: "POST" });
				renderInvoice(res.data);
				showFb("fb-hoa-don", `Hóa đơn ${res.data.maHoaDon} đã thanh toán (${res.data.trangThai}).`);
			} catch (err) { handleErr("fb-hoa-don", err); }
		});

		// 6. Tra cứu Audit
		document.getElementById("form-audit-query").addEventListener("submit", async e => {
			e.preventDefault();
			const id = Number(document.getElementById("audit-don-id").value);
			try {
				const res = await apiFetch(`/api/don-thuoc/${id}/lich-su`);
				state.liveAudits = res.data || [];
				if (state.mode !== "real") state.mode = "real";
				renderAuditView();
				showFb("fb-audit", `Tìm thấy ${state.liveAudits.length} bản ghi lịch sử chỉnh sửa từ fn_lich_su_don.`);
			} catch (err) { handleErr("fb-audit", err); }
		});

		document.getElementById("btn-run-sql").addEventListener("click", () => {
			renderBackendView();
			showAlert({ type: "success", code: state.selectedSqlCode, title: "Đã chạy truy vấn minh họa", message: `Hiển thị kết quả câu ${state.selectedSqlCode} từ database/queries.sql.` });
		});

		document.getElementById("btn-clear-traces").addEventListener("click", () => {
			state.traces = [];
			renderTraces();
		});
	}

	/* ==================== INIT ==================== */
	document.addEventListener("DOMContentLoaded", () => {
		const today = todayIso();
		document.getElementById("lh-ngay").value = today;
		document.getElementById("filter-lh-date").value = today;

		const savedTheme = localStorage.getItem(THEME_KEY);
		applyTheme(savedTheme === "dark");
		const savedFont = localStorage.getItem(FONT_KEY);
		applyFontScale(["normal", "large", "xlarge"].includes(savedFont) ? savedFont : "normal");

		wireEvents();
		applyMode(state.mode, false);
		checkHealth();
	});
})();
