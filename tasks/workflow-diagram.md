# Workflow Diagram: Sistem Pelacakan Limbah Radioaktif

Berikut adalah visualisasi alur kerja (workflow) berdasarkan PRD, mulai dari registrasi bahan hingga pengelolaan limbah.

```mermaid
graph TD
    %% Actors
    Produsen([🏭 Produsen/Importir])
    Fasilitas([🏥 Fasilitas RS/Industri])
    Pengelola([biohazard_sign Pengelola Limbah])
    Regulator([👮 Regulator/BAPETEN])
    Blockchain[(🔗 Blockchain Ledger)]

    %% Stage 1: Inisiasi
    subgraph "1. Registrasi & Distribusi Awal"
        Produsen -->|1. Input Data Bahan & Buat Aset| App_P[Aplikasi]
        App_P -->|2. Generate QR Code| QR[QR Code Fisik]
        App_P -.->|3. Record 'Created'| Blockchain
    end

    %% Stage 2: Transfer
    subgraph "2. Rantai Kepemilikan (Chain of Custody)"
        Produsen -->|4. Kirim Barang| Fasilitas
        Produsen -->|5. Request Transfer| App_P
        App_P -.->|Update Status: 'In Transit'| Blockchain
        
        Fasilitas -->|6. Scan QR & Terima Barang| App_F[Aplikasi]
        App_F -.->|7. Record 'Accepted' + GPS/Time| Blockchain
    end

    %% Stage 3: Penggunaan & Perubahan Status
    subgraph "3. Penggunaan & Deklarasi Limbah"
        Fasilitas -->|8. Gunakan Bahan| Fasilitas
        Fasilitas -->|9. Ubah Status ke 'Limbah'| App_F
        App_F -->|10. Input Data Sisa Radiasi| App_F
        App_F -.->|11. Record 'Disused/Waste'| Blockchain
    end

    %% Stage 4: Pengelolaan Limbah
    subgraph "4. Pengelolaan Akhir"
        Fasilitas -->|12. Kirim Limbah| Pengelola
        Fasilitas -->|13. Request Transfer Limbah| App_F
        
        Pengelola -->|14. Scan QR & Terima Limbah| App_W[Aplikasi]
        App_W -.->|15. Record 'Waste Received'| Blockchain
        
        Pengelola -->|16. Proses/Simpan Limbah| Pengelola
        Pengelola -->|17. Update Status Akhir| App_W
        App_W -.->|18. Record 'Stored/Processed'| Blockchain
    end

    %% Stage 5: Pengawasan
    subgraph "5. Monitoring & Audit"
        Regulator -->|19. Pantau Dashboard| Dashboard
        Dashboard <-->|20. Read History| Blockchain
        Blockchain -.->|Alert: Transit Lama| Regulator
        Regulator -->|21. Audit Jejak Digital| Blockchain
    end

    %% Styling
    classDef actor fill:#f9f,stroke:#333,stroke-width:2px;
    classDef system fill:#e1f5fe,stroke:#0277bd,stroke-width:2px;
    classDef ledger fill:#fff3e0,stroke:#ff9800,stroke-width:2px;
    
    class Produsen,Fasilitas,Pengelola,Regulator actor;
    class App_P,App_F,App_W,Dashboard system;
    class Blockchain ledger;
```

## Penjelasan Alur

1.  **Registrasi (Produsen/Importir):**
    *   Bahan didaftarkan ke sistem. QR Code dicetak dan ditempel pada wadah.
    *   Status awal tercatat di Blockchain.

2.  **Transfer (Handshake Digital):**
    *   Saat barang dikirim, status berubah menjadi "In Transit".
    *   Penerima (RS/Industri) **wajib scan QR** untuk konfirmasi penerimaan. Ini mencatat perpindahan kepemilikan, lokasi (GPS), dan waktu secara permanen.

3.  **Penggunaan & Limbah:**
    *   Saat bahan habis/kadaluarsa, status diubah menjadi "Limbah" (Disused).
    *   Data teknis (sisa radiasi) ditambahkan.

4.  **Pengelolaan Limbah:**
    *   Limbah diserahkan ke Pengelola Limbah dengan proses *scan handshake* yang sama.
    *   Status akhir (misal: Disimpan di Gudang Limbah) dicatat.

5.  **Monitoring (Regulator):**
    *   Regulator memantau seluruh pergerakan secara *real-time* (atau mendekati real-time).
    *   Jika ada barang "In Transit" terlalu lama, sistem memberikan notifikasi (Alert).




