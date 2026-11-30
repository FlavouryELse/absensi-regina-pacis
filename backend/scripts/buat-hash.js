// Jalankan sekali untuk membuat hash password:
//   node scripts/buat-hash.js 123456
// lalu salin hasilnya ke kolom siswa.password_hash.
// Disarankan: password awal = tanggal lahir (ddmmyyyy), siswa diminta menggantinya.
const bcrypt = require("bcryptjs");
const pw = process.argv[2];
if (!pw) {
  console.log("Pemakaian: node scripts/buat-hash.js <password>");
  process.exit(1);
}
bcrypt.hash(pw, 10).then((h) => console.log(h));
