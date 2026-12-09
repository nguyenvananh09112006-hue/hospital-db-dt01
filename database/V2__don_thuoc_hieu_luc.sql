
-- BUOC 1: KIEM TRA CAC COT CUA BANG DON_THUOC

SELECT
    column_name,
    data_type
FROM information_schema.columns
WHERE table_name = 'don_thuoc'
ORDER BY ordinal_position;


-- BUOC 2: KIEM TRA DON THUOC BI TRUNG CA KHAM

SELECT
    ca_kham_id,
    COUNT(*) AS so_don
FROM don_thuoc
WHERE trang_thai <> 'DA_HUY'
GROUP BY ca_kham_id
HAVING COUNT(*) > 1;

-- V2: Moi ca kham toi da 1 don thuoc con hieu luc
-- Gia dinh theo muc 1.4 dac ta

CREATE UNIQUE INDEX uq_don_thuoc_ca_kham_hieu_luc
ON don_thuoc (ca_kham_id)
WHERE trang_thai <> 'DA_HUY';

SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'don_thuoc'
AND indexname = 'uq_don_thuoc_ca_kham_hieu_luc';