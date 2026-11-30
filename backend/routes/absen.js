const router = require("express").Router();
const jwt = require("jsonwebtoken");
const db = require("../db");
const { hitungJarak } = require("../utils/geo");
const { kirimWhatsApp } = require("../utils/notif");

const SEKOLAH = {
  lat: parseFloat(process.env.SCHOOL_LAT),
  lng: parseFloat(process.env.SCHOOL_LNG),
};
const RADIUS_MAKS = 1000; // meter
const AKURASI_MAKS = 1000; // meter
const JAM_MASUK = process.env.JAM_MASUK || "07:00"; // WIB, lewat dari ini = terlambat

function auth(req, res, next) {
  try {
    const token = req.headers.authorization.split(" ")[1];
    req.user = jwt.verify(token, process.env.JWT_SECRET);
    next();
  } catch {
    res.status(401).json({ error: "Sesi berakhir, silakan login ulang" });
  }
}

router.post("/absen", auth, async (req, res) => {
  const { latitude, longitude, accuracy } = req.body;
  if (typeof latitude !== "number" || typeof longitude !== "number")
    return res.status(400).json({ error: "Koordinat tidak valid" });
  if (typeof accuracy === "number" && accuracy > AKURASI_MAKS)
    return res.status(400).json({ error: "Akurasi GPS terlalu rendah, coba di tempat terbuka." });

  // 1. Validasi radius
  const jarak = Math.round(hitungJarak(latitude, longitude, SEKOLAH.lat, SEKOLAH.lng));
  if (jarak > RADIUS_MAKS)
    return res.status(403).json({
      error: `Absen ditolak. Kamu berada ${jarak} m dari sekolah (maks ${RADIUS_MAKS} m).`,
    });

  // 2. Waktu WIB + tentukan status terlambat
  const sekarang = new Date();
  const tanggal = sekarang.toLocaleDateString("sv-SE", { timeZone: "Asia/Jakarta" });
  const jam = sekarang.toLocaleTimeString("en-GB", {
    timeZone: "Asia/Jakarta", hour: "2-digit", minute: "2-digit", hour12: false,
  }); // "07:05"
  const status = jam > JAM_MASUK ? "terlambat" : "hadir"; // "07:00" masih tepat waktu

  let log;
  try {
    const r = await db.query(
      `INSERT INTO log_absensi (siswa_id, tanggal, status, latitude, longitude, jarak_meter)
       VALUES ($1,$2,$3,$4,$5,$6) RETURNING id`,
      [req.user.id, tanggal, status, latitude, longitude, jarak]
    );
    log = r.rows[0];
  } catch (e) {
    if (e.code === "23505")
      return res.status(409).json({ error: "Kamu sudah absen hari ini" });
    throw e;
  }

  // 3. Notifikasi ke orangtua
  const { rows } = await db.query(
    `SELECT s.nama, o.no_whatsapp
       FROM siswa s JOIN orangtua o ON o.siswa_id = s.id
      WHERE s.id = $1`, [req.user.id]
  );

  let sukses = false;
  for (const o of rows) {
    let pesan = `Halo Bapak/Ibu, ${o.nama} telah tiba di SMA Regina Pacis pada pukul ${jam} WIB.`;
    if (status === "terlambat") pesan += ` (Terlambat, batas masuk ${JAM_MASUK} WIB)`;
    sukses = (await kirimWhatsApp(o.no_whatsapp, pesan).catch(() => false)) || sukses;
  }
  await db.query("UPDATE log_absensi SET notif_status=$1 WHERE id=$2",
    [sukses ? "sent" : "failed", log.id]);

  res.json({
    message: `Absen berhasil pukul ${jam} WIB`,
    status, jam, jarak, notif: sukses,
  });
});

router.get("/riwayat", auth, async (req, res) => {
  const { rows } = await db.query(
    `SELECT waktu, status, jarak_meter, notif_status FROM log_absensi
      WHERE siswa_id=$1 ORDER BY waktu DESC LIMIT 60`, [req.user.id]
  );
  res.json(rows);
});

module.exports = router;
