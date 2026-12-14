-- MODUL 08: INDEKS DAN OPTIMASI KUERI
-- Database: kpn | PostgreSQL
--
-- PERHATIAN:
-- Tabel barang dan gudang pada praktikum memiliki ID 1-3,
-- sehingga generator data disesuaikan agar memenuhi foreign key.
-- Jangan jalankan INSERT 100.000 baris lebih dari satu kali.
-- DROP TABLE riwayat_masuk tidak dijalankan otomatis agar data aman.

-- 1. Membuat tabel utama
CREATE TABLE IF NOT EXISTS riwayat_masuk (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tanggal TIMESTAMPTZ NOT NULL,
    id_barang INT NOT NULL REFERENCES barang(id),
    id_gudang INT NOT NULL REFERENCES gudang(id),
    jumlah INT NOT NULL CHECK (jumlah > 0)
);

-- 2. Mengisi 100.000 baris (jalankan satu kali pada tabel kosong)
INSERT INTO riwayat_masuk (tanggal, id_barang, id_gudang, jumlah)
SELECT
    TIMESTAMPTZ '2024-01-01 00:00+07' + (i * INTERVAL '11 minutes'),
    (i % 3) + 1,
    (i % 3) + 1,
    (i * 7 % 97) + 1
FROM generate_series(1, 100000) AS i;

-- Verifikasi data
SELECT COUNT(*) AS total_baris,
       MIN(tanggal)::date AS awal,
       MAX(tanggal)::date AS akhir
FROM riwayat_masuk;

-- 3. Pengukuran sebelum indeks
EXPLAIN ANALYZE
SELECT COUNT(*), SUM(jumlah)
FROM riwayat_masuk
WHERE tanggal >= '2025-06-01'
  AND tanggal < '2025-07-01';

-- 4. Indeks B-tree dan pengukuran sesudah indeks
CREATE INDEX idx_riwayat_tanggal
ON riwayat_masuk (tanggal);

EXPLAIN ANALYZE
SELECT COUNT(*), SUM(jumlah)
FROM riwayat_masuk
WHERE tanggal >= '2025-06-01'
  AND tanggal < '2025-07-01';

-- 5. Memperbarui statistik dan menguji kueri berselektivitas rendah
ANALYZE riwayat_masuk;

EXPLAIN ANALYZE
SELECT COUNT(*)
FROM riwayat_masuk
WHERE tanggal >= '2024-03-01';

-- 6. Membuat tabel uji
CREATE TABLE uji_tanpa_indeks
(LIKE riwayat_masuk INCLUDING IDENTITY);

CREATE TABLE uji_dengan_indeks
(LIKE riwayat_masuk INCLUDING IDENTITY);

-- Tiga indeks tambahan pada tabel uji_dengan_indeks
CREATE INDEX idx_uji_tanggal ON uji_dengan_indeks (tanggal);
CREATE INDEX idx_uji_barang ON uji_dengan_indeks (id_barang);
CREATE INDEX idx_uji_gudang ON uji_dengan_indeks (id_gudang);

-- 7. Mengukur INSERT tanpa indeks tambahan (20.000 baris)
INSERT INTO uji_tanpa_indeks (tanggal, id_barang, id_gudang, jumlah)
SELECT tanggal, id_barang, id_gudang, jumlah
FROM riwayat_masuk
LIMIT 20000;

-- 8. Mengukur INSERT dengan tiga indeks (20.000 baris)
INSERT INTO uji_dengan_indeks (tanggal, id_barang, id_gudang, jumlah)
SELECT tanggal, id_barang, id_gudang, jumlah
FROM riwayat_masuk
LIMIT 20000;

-- 9. Bersihkan tabel uji setelah durasi dicatat
DROP TABLE IF EXISTS uji_tanpa_indeks, uji_dengan_indeks;
