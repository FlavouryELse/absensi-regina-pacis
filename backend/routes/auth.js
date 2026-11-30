const router = require("express").Router();
const jwt = require("jsonwebtoken");
const bcrypt = require("bcryptjs");
const rateLimit = require("express-rate-limit");
const db = require("../db");

// Batasi percobaan login: 10x per 15 menit per IP (cegah tebak password)
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 10,
  message: { error: "Terlalu banyak percobaan. Coba lagi 15 menit lagi." },
});

router.post("/login", limiter, async (req, res) => {
  const { nis, password } = req.body;
  if (!nis || !password)
    return res.status(400).json({ error: "NIS dan password wajib diisi" });

  const { rows } = await db.query(
    "SELECT id, nis, nama, password_hash FROM siswa WHERE nis = $1",
    [String(nis).trim()]
  );

  // pesan error sama untuk NIS salah maupun password salah
  const ok = rows.length && (await bcrypt.compare(password, rows[0].password_hash));
  if (!ok) return res.status(401).json({ error: "NIS atau password salah" });

  const token = jwt.sign({ id: rows[0].id }, process.env.JWT_SECRET, { expiresIn: "7d" });
  res.json({ token, siswa: { nis: rows[0].nis, nama: rows[0].nama } });
});

module.exports = router;
