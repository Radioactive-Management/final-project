# Product Requirements Document (PRD): Sistem Pelacakan & Manajemen Limbah Radioaktif Berbasis Blockchain

## 1. Pendahuluan/Ringkasan
Proyek ini bertujuan untuk mengembangkan aplikasi pelacakan siklus hidup bahan radioaktif dan limbah nuklir di Indonesia. Inisiatif ini dilatarbelakangi oleh insiden pembuangan limbah radioaktif ilegal (seperti kasus di Cikande), yang menyoroti celah dalam pengawasan manual saat ini.

Sistem ini akan memanfaatkan teknologi **Blockchain** untuk menciptakan "Chain of Custody" (Rantai Kepemilikan) yang tidak dapat dipalsukan (immutable). Aplikasi ini akan menghubungkan seluruh pemangku kepentingan—mulai dari produsen/importir, fasilitas pengguna (rumah sakit/industri), pengelola limbah, hingga badan pengawas (BAPETEN)—untuk memastikan setiap gram bahan radioaktif tercatat dan dapat dipertanggungjawabkan keberadaannya.

## 2. Tujuan (Goals)
*   **Mencegah Pembuangan Ilegal:** Memastikan 100% bahan radioaktif yang masuk ke dalam sistem memiliki jejak audit yang jelas hingga pembuangan akhir atau penyimpanan aman.
*   **Transparansi & Akuntabilitas:** Menciptakan satu sumber kebenaran (single source of truth) mengenai kepemilikan dan status bahan radioaktif yang dapat diakses oleh semua pihak berwenang.
*   **Efisiensi Pengawasan:** Mempermudah regulator dalam memantau pergerakan bahan berbahaya tanpa perlu audit manual yang lambat.

## 3. User Stories
*   **Sebagai Importir/Produsen**, saya ingin mendaftarkan bahan radioaktif baru ke dalam sistem dan membuat QR Code unik, agar bahan tersebut teridentifikasi sejak awal rantai pasok.
*   **Sebagai Petugas Fasilitas (RS/Industri)**, saya ingin memindai QR Code saat menerima bahan dan mengonfirmasi penerimaan di aplikasi, agar perpindahan tanggung jawab tercatat secara digital.
*   **Sebagai Pengelola Limbah**, saya ingin mencatat status bahan yang telah habis pakai (menjadi limbah) dan proses pengemasannya, agar regulator tahu bahwa limbah tersebut sedang dalam proses pengelolaan yang benar.
*   **Sebagai Regulator (BAPETEN)**, saya ingin melihat riwayat lengkap (provenance) dari sebuah wadah limbah yang ditemukan, agar saya bisa melacak siapa pemilik terakhir yang bertanggung jawab jika terjadi pembuangan ilegal.
*   **Sebagai Auditor**, saya ingin memverifikasi data di blockchain, untuk memastikan catatan kepemilikan tidak pernah diubah atau dimanipulasi oleh pihak manapun.

## 4. Kebutuhan Fungsional (Functional Requirements)

### 4.1. Manajemen Inventaris & Identifikasi
1.  Sistem harus memungkinkan pembuatan profil digital (aset digital) untuk setiap wadah/batch bahan radioaktif.
2.  Sistem harus menghasilkan **QR Code unik** yang dapat dicetak untuk ditempelkan pada fisik wadah bahan.
3.  Sistem harus menyimpan data spesifikasi bahan (jenis isotop, aktivitas awal, tanggal produksi) yang terhubung dengan ID aset tersebut.

### 4.2. Pelacakan Rantai Kepemilikan (Chain of Custody)
4.  Sistem harus mewajibkan "Jabat Tangan Digital" (Digital Handshake) saat perpindahan barang: Pihak Pengirim membuat permintaan transfer, dan Pihak Penerima harus memindai QR & menyetujui penerimaan (Sign Transaction).
5.  Setiap perpindahan kepemilikan (Transfer of Ownership) harus dicatat di Blockchain sebagai transaksi yang tidak bisa diubah.
6.  Sistem harus mencatat lokasi (koordinat GPS dari perangkat pemindai) dan waktu (timestamp) pada setiap pemindaian.

### 4.3. Manajemen Status Limbah
7.  Pengguna harus dapat mengubah status aset dari "Aktif" menjadi "Limbah/Disused" ketika bahan sudah tidak terpakai.
8.  Sistem harus mewajibkan input data tambahan saat status berubah menjadi limbah (misal: tingkat radiasi sisa saat pengukuran terakhir).

### 4.4. Pengawasan & Pelaporan (Regulator View)
9.  Sistem harus memiliki dashboard khusus untuk Regulator untuk melihat peta sebaran bahan radioaktif aktif dan limbah.
10. Sistem harus memberikan notifikasi "Alert" jika ada bahan yang statusnya "In Transit" (sedang dikirim) melebihi batas waktu yang wajar tanpa konfirmasi penerimaan.

## 5. Non-Goals (Di Luar Lingkup MVP)
*   **Pelacakan IoT Real-time:** Integrasi sensor GPS/Radiasi aktif pada setiap wadah (tahap ini fokus pada pemindaian di titik serah terima, bukan pelacakan posisi live 24/7).
*   **Pembayaran Otomatis:** Fitur pembayaran jasa pengelolaan limbah menggunakan cryptocurrency (fokus pada data logistik dan keamanan, bukan finansial).
*   **Sistem Manajemen Dokumen Legal Penuh:** Aplikasi tidak menggantikan sistem perizinan BAPETEN (Balis Online) yang sudah ada, tetapi melengkapinya dengan data lapangan.

## 6. Pertimbangan Desain (Design Considerations)
*   **Mobile-First:** Petugas lapangan (di gudang, RS, atau truk pengangkut) akan menggunakan aplikasi ini melalui smartphone untuk memindai QR Code.
*   **Offline Mode:** Aplikasi harus bisa menyimpan data pemindaian sementara jika tidak ada sinyal internet (misal: di bunker penyimpanan beton tebal) dan menyinkronkannya ke blockchain saat kembali online.
*   **UI Sederhana:** Antarmuka harus sangat jelas dan meminimalkan kesalahan input, dengan tombol besar untuk aksi utama (TERIMA, KIRIM, PINDAI).

## 7. Pertimbangan Teknis (Technical Considerations)
*   **Blockchain:** Menggunakan private/consortium blockchain (seperti Hyperledger Besu atau Quorum) atau Public Blockchain dengan Layer 2 (seperti Polygon) untuk efisiensi biaya gas, namun data sensitif (lokasi persis, nama perusahaan) mungkin perlu dienkripsi atau disimpan secara off-chain (hash only on-chain).
*   **Identitas:** Integrasi dengan wallet crypto atau sistem manajemen kunci privat yang diabstraksi (account abstraction) agar user awam tidak kesulitan menyimpan private key.
*   **Backend:** Database tradisional (SQL/NoSQL) tetap diperlukan untuk menyimpan data metadata yang besar/cepat, sedangkan hash data dan status kepemilikan disimpan di Blockchain.

## 8. Metrik Kesuksesan (Success Metrics)
*   **Integritas Data:** 100% konsistensi antara fisik barang dan catatan digital pada audit acak.
*   **Adopsi:** Semua pemangku kepentingan utama dalam pilot project berhasil melakukan serah terima digital tanpa hambatan teknis fatal.
*   **Waktu Respons:** Kemampuan regulator melacak asal-usul limbah (traceback) dalam waktu kurang dari 5 menit (dibandingkan hari/minggu dengan cara manual).

## 9. Pertanyaan Terbuka (Open Questions)
*   Apakah data spesifik mengenai jenis isotop nuklir bersifat rahasia negara yang memerlukan enkripsi tingkat tinggi di blockchain?
*   Bagaimana mekanisme "Force Majeure" jika QR code fisik rusak atau wadah hancur dalam kecelakaan? Bagaimana cara mengupdate status aset di blockchain tanpa pemindaian?
*   Platform blockchain mana yang paling sesuai dengan regulasi data di Indonesia saat ini?



