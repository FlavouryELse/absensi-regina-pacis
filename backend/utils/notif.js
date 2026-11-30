async function kirimWhatsApp(nomor, pesan) {
  const res = await fetch("https://api.fonnte.com/send", {
    method: "POST",
    headers: {
      Authorization: process.env.FONNTE_TOKEN,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ target: nomor, message: pesan }),
  });
  const data = await res.json();
  return data.status === true;
}

module.exports = { kirimWhatsApp };
