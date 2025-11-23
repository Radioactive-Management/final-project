# Langkah-langkah Workflow Sistem Pelacakan Limbah Radioaktif

Berikut adalah penjelasan rinci langkah demi langkah (step-by-step) untuk alur kerja sistem, dibagi berdasarkan tahapan siklus hidup bahan radioaktif.

## Tahap 1: Registrasi & Pembuatan Aset (Produsen/Importir)

Tujuan: Mendaftarkan bahan radioaktif baru ke dalam sistem blockchain agar dapat dilacak.

1.  **Login Produsen:** Importir atau Produsen masuk ke aplikasi menggunakan akun terverifikasi.
2.  **Input Data Aset:** Produsen memasukkan detail bahan radioaktif:
    *   Nama Bahan/Isotop (misal: Cobalt-60).
    *   Aktivitas Awal (Becquerel/Curie).
    *   Nomor Batch/Serial Produksi.
    *   Tanggal Produksi.
3.  **Generate QR Code:** Sistem membuat data digital (aset) di blockchain dan menghasilkan QR Code unik yang mewakili ID aset tersebut.
4.  **Pelabelan Fisik:** Produsen mencetak QR Code dan menempelkannya pada wadah fisik bahan radioaktif.
5.  **Konfirmasi Pembuatan:** Status aset di blockchain tercatat sebagai **"CREATED"** (Dibuat) dan berada di lokasi/kepemilikan Produsen.

## Tahap 2: Distribusi & Transfer (Rantai Kepemilikan)

Tujuan: Memindahkan kepemilikan aset secara aman dan tercatat dari pengirim ke penerima.

6.  **Inisiasi Pengiriman (Produsen):**
    *   Produsen memilih aset yang akan dikirim di aplikasi.
    *   Produsen menunjuk penerima (misal: Rumah Sakit A).
    *   Produsen menekan tombol "Kirim".
    *   Status aset berubah menjadi **"IN_TRANSIT"**.
7.  **Pengiriman Fisik:** Barang dibawa oleh kurir/logistik ke lokasi tujuan.
8.  **Penerimaan & Scan (Fasilitas/RS):**
    *   Petugas di fasilitas tujuan menerima barang fisik.
    *   Petugas membuka aplikasi dan memindai (scan) QR Code pada wadah.
    *   Aplikasi mencatat **Lokasi GPS** dan **Waktu (Timestamp)** pemindaian.
9.  **Konfirmasi Penerimaan:**
    *   Petugas memverifikasi kondisi fisik barang.
    *   Petugas menekan "Terima" (Accept) di aplikasi.
    *   Status aset berubah menjadi **"ACTIVE"** (Aktif) dan kepemilikan berpindah secara digital ke Fasilitas/RS.

## Tahap 3: Penggunaan & Deklarasi Limbah (Fasilitas/RS)

Tujuan: Mengubah status aset saat bahan sudah tidak digunakan lagi atau habis masa pakainya.

10. **Penggunaan Rutin:** Bahan digunakan untuk keperluan medis/industri (status tetap "ACTIVE").
11. **Deklarasi Limbah:**
    *   Saat bahan sudah tidak layak pakai, Petugas Fasilitas memilih aset tersebut di aplikasi.
    *   Petugas menekan tombol "Ubah Status ke Limbah".
12. **Input Data Limbah:**
    *   Petugas wajib memasukkan data pengukuran terakhir (misal: sisa radiasi).
    *   Status aset berubah menjadi **"WASTE"** (Limbah).

## Tahap 4: Pengelolaan Akhir (Pengelola Limbah)

Tujuan: Menyerahkan limbah ke pihak yang berwenang mengelola/menyimpan limbah radioaktif.

13. **Permintaan Penjemputan:** Fasilitas meminta pengelola limbah untuk mengambil barang (Proses transfer dimulai lagi seperti Tahap 2).
14. **Serah Terima Limbah:**
    *   Pengelola Limbah datang dan memindai QR Code.
    *   Kepemilikan berpindah ke Pengelola Limbah.
15. **Pemrosesan/Penyimpanan:**
    *   Limbah dibawa ke fasilitas pengelolaan.
    *   Jika limbah diolah atau disimpan dalam penyimpanan jangka panjang (interim storage).
16. **Update Status Akhir:**
    *   Pengelola mengupdate status akhir aset.
    *   Status aset berubah menjadi **"DISPOSED"** (Dibuang/Disimpan Permanen).
    *   Siklus hidup aset selesai, namun data sejarah tetap abadi di blockchain.

## Tahap 5: Pengawasan (Regulator/BAPETEN)

Tujuan: Memantau kepatuhan dan mendeteksi anomali.

17. **Monitoring Dashboard:** Regulator melihat peta sebaran aset secara real-time.
18. **Deteksi Anomali (Alert System):**
    *   Jika ada aset dengan status "IN_TRANSIT" melebihi batas waktu wajar (misal: > 24 jam untuk pengiriman dalam kota), sistem mengirim notifikasi merah ke Regulator.
19. **Audit Trail:**
    *   Jika ditemukan wadah limbah tak bertuan, Regulator dapat men-scan QR Code (atau memasukkan ID aset) untuk melihat seluruh riwayat: "Siapa pembuatnya? Siapa pemilik terakhirnya? Kapan terakhir di-scan?".




