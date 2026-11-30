-- Skema database (PostgreSQL / Supabase)

CREATE TABLE siswa (
  id             SERIAL PRIMARY KEY,
  nis            VARCHAR(20) UNIQUE NOT NULL,
  nama           VARCHAR(100) NOT NULL,
  kelas          VARCHAR(10),
  password_hash  TEXT NOT NULL,            -- hash bcrypt, JANGAN simpan password asli
  created_at     TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE orangtua (
  id           SERIAL PRIMARY KEY,
  siswa_id     INT NOT NULL REFERENCES siswa(id) ON DELETE CASCADE,
  nama         VARCHAR(100),
  no_whatsapp  VARCHAR(20) NOT NULL,       -- format 628xxxxxxxxxx
  email        VARCHAR(100)
);

CREATE TABLE log_absensi (
  id            SERIAL PRIMARY KEY,
  siswa_id      INT NOT NULL REFERENCES siswa(id),
  waktu         TIMESTAMPTZ NOT NULL DEFAULT now(),
  tanggal       DATE NOT NULL,             -- tanggal WIB, mencegah absen ganda
  status        VARCHAR(10) NOT NULL DEFAULT 'hadir',  -- hadir | terlambat
  latitude      DOUBLE PRECISION,
  longitude     DOUBLE PRECISION,
  jarak_meter   INT,
  notif_status  VARCHAR(10) DEFAULT 'pending',          -- pending | sent | failed
  UNIQUE (siswa_id, tanggal)
);
