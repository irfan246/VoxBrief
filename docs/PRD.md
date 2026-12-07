# Product Requirements Document (PRD) — VoxBrief

**Versi:** 1.0 (MVP)  
**Status:** Draft Final  
**Tujuan Proyek:** Pemakaian Pribadi & Portfolio Engineering  
**Prinsip Utama:** **100% Gratis (\$0 Infrastructure & API Cost)**, *Local-First*, Cepat, dan Rapi.

---

## 1. Ringkasan Eksekutif

### 1.1 Latar Belakang Masalah
Ide brilian, poin rapat penting, atau *braindump* sering muncul saat pengguna sedang sibuk atau malas mengetik. Merekam *voice note* biasa memang cepat, tetapi hasilnya sulit dicari kembali, panjang untuk didengarkan ulang, dan tidak langsung berubah menjadi daftar tindakan nyata (*actionable*).

### 1.2 Solusi
**VoxBrief** adalah aplikasi mobile *voice-to-action* berbasis **Flutter** dengan pendekatan **Local-First**. Pengguna cukup menekan satu tombol untuk merekam suara, lalu AI (via Cloud AI Free Tier) secara otomatis:
1. Mengubah suara menjadi teks (*Speech-to-Text*), termasuk bahasa campur Indonesia–Inggris.
2. Merangkum inti pembicaraan dan poin-poin penting.
3. Mengekstrak daftar tugas (*To-Do / Action Items*) yang rapi dan siap dicentang.

### 1.3 Target Pengguna & Ruang Lingkup
- **Pengguna Utama:** Pemakaian pribadi (produktivitas harian) & proyek *portfolio* mobile engineering.
- **Batasan Biaya:** \$0/bulan. Tidak menggunakan backend server berbayar, tidak menyimpan file audio di cloud storage, dan memanfaatkan Free Tier API dengan limit tinggi.

---

## 2. Arsitektur Sistem & Tech Stack (\$0 Cost)

Aplikasi menggunakan arsitektur **Client-Only (Tanpa Backend Custom)** dengan penyimpanan utama di perangkat pengguna (*Local-First*).

```mermaid
flowchart TD
    A["Pengguna Rekam Suara (.m4a)"] --> B["Local File System (Audio)"]
    B --> C["Local DB (SQLite / Drift)"]
    C --> D{"Koneksi Internet?"}
    D -- "Tidak (Offline)" --> E["Antrean Lokal (Pending Queue)"]
    D -- "Ya (Online)" --> F["Cloud AI Free Tier (Direct from Client)"]
    F -->|"Opsi 1: 1-Step Multimodal"| G["Google Gemini Flash API"]
    F -->|"Opsi 2: 2-Step Pipeline"| H["Groq API (Whisper + Llama 3.3)"]
    G --> I["Structured JSON (Transcript, Summary, To-Do)"]
    H --> I
    I --> C
    C -.->|"Opsional Sync (Teks/JSON saja)"| J["Supabase Free Tier (Auth + Postgres)"]
```

### 2.1 Rincian Tech Stack
| Komponen | Teknologi | Alasan & Batas Gratis |
| :--- | :--- | :--- |
| **Mobile Framework** | **Flutter** (Dart) | 1 codebase (Android & iOS), performa UI tinggi, ekosistem lokal DB & audio matang. |
| **State Management** | `flutter_riverpod` | Ringan, testable, cocok untuk state async (rekaman, antrean AI, sync). |
| **Local Database** | `drift` (SQLite) | Type-safe, mendukung Full-Text Search (FTS5), 100% gratis & offline. |
| **Audio Recorder** | `record` (format `.m4a` AAC, 16kHz mono) | Ukuran file sangat kecil (~1 MB per 5–8 menit), hemat kuota upload & storage HP. |
| **AI Engine (Primary)** | **Google Gemini API (Flash)** | Free Tier mendukung *native audio input*: 1 API call langsung menghasilkan transkrip + ringkasan + to-do. |
| **AI Engine (Fallback)** | **Groq API Free Tier** | `whisper-large-v3-turbo` (sangat akurat untuk B. Indonesia & *code-switching*) + `llama-3.3-70b-versatile`. |
| **Keamanan API Key** | `flutter_secure_storage` | Menyimpan API Key (BYOK — *Bring Your Own Key*) secara terenkripsi di perangkat, aman untuk repo portfolio publik. |
| **Auth & Sync (Opsional)** | **Supabase Free Tier** | Gratis hingga 50.000 MAU & 500 MB Postgres DB. **Hanya sinkronisasi data teks & JSON** (file audio tetap lokal di HP). |

---

## 3. Fitur Utama (MVP v1.0)

### F1: Quick Voice Recording
- **1-Tap Record:** Tombol rekam besar di halaman utama untuk langsung mulai merekam.
- **Kontrol Rekaman:** Pause, Resume, Cancel, dan Save, disertai indikator durasi serta *audio waveform* sederhana.
- **Kompresi Otomatis:** Audio disimpan lokal dalam format `.m4a` (AAC, 16kHz, mono).

### F2: AI Processing & Offline Queue
- Setelah rekaman disimpan, jika internet tersedia, audio langsung dikirim ke provider AI aktif (Gemini atau Groq).
- Jika sedang *offline* atau terkena *rate limit* (HTTP 429), catatan masuk status `pending` / `failed` dan bisa diproses ulang dengan satu tombol (*Retry*) atau otomatis saat online.

### F3: Smart Summary & Transcript View
- Menampilkan hasil olahan AI dalam struktur yang mudah dibaca:
  - **Auto-Title:** Judul singkat otomatis dari isi pembicaraan.
  - **Auto-Category:** Klasifikasi otomatis (`Ide`, `Rapat`, `Braindump`, `Lainnya`).
  - **Ringkasan Eksekutif:** 2–3 kalimat inti pembicaraan.
  - **Poin Penting:** Daftar *bullet points* hal-hal utama.
  - **Full Transcript:** Teks transkrip lengkap (dapat di-*collapse* dan diedit manual jika ada typo).
- Pemutar audio mini (*audio player*) untuk mendengarkan ulang rekaman asli.

### F4: Action Items (To-Do Checklist)
- Setiap catatan memiliki daftar *Action Items* hasil ekstraksi AI.
- Pengguna dapat:
  - Mencoret/mencentang tugas selesai (`is_completed`).
  - Menambah, mengedit, atau menghapus item tugas secara manual.
  - Melihat label prioritas (`High`, `Medium`, `Low`) dan petunjuk waktu (`due_date_hint`, misal *"Besok"*, *"Jumat"*).
- Halaman/Tab khusus **"Semua Tugas"** untuk melihat seluruh to-do yang belum selesai dari berbagai catatan suara.

### F5: Share & Export Markdown
- Tombol **Copy as Markdown** (menyalin judul, ringkasan, poin penting, dan checklist `[ ]` / `[x]` ke clipboard).
- Tombol **Share** menggunakan *native share sheet* (untuk dikirim ke WhatsApp, Notion, Apple Notes, Google Keep, dll).

### F6: Local Search & Riwayat
- Daftar riwayat catatan diurutkan dari yang terbaru, dengan filter kategori (`Semua`, `Ide`, `Rapat`, `Braindump`).
- Pencarian teks instan (*local search*) berdasarkan judul, ringkasan, dan isi transkrip.

### F7: Settings, BYOK & Optional Cloud Sync
- Pengaturan API Key (Gemini / Groq) dengan tombol **"Test Connection"**.
- Pilihan mode tanpa login (*Local-Only*) atau login **Supabase** (Google Sign-In / Email) untuk *backup & sync* catatan teks/to-do antar perangkat.

---

## 4. User Flow Utama

1. Pengguna membuka aplikasi → langsung melihat daftar catatan & tombol **Rekam** (tidak wajib login).
2. Pengguna menekan tombol **Rekam**, berbicara (misal catatan rapat atau ide), lalu menekan **Selesai**.
3. Aplikasi menyimpan file `.m4a` ke storage lokal dan mencatat entri baru di SQLite dengan status `processing`.
4. Aplikasi mengirim audio ke Gemini/Groq API → menerima JSON terstruktur → memperbarui SQLite (`completed`).
5. Pengguna melihat **Judul, Ringkasan, Poin Penting, dan Checklist To-Do** yang rapi.
6. Pengguna mencentang tugas yang sudah dikerjakan atau menekan **Copy / Share Markdown**.

---

## 5. Skema Database (Local SQLite & Supabase Sync)

### Tabel `notes`
| Kolom | Tipe | Keterangan |
| :--- | :--- | :--- |
| `id` | `TEXT (UUID)` | Primary Key |
| `title` | `TEXT` | Judul (dari AI atau edit manual) |
| `category` | `TEXT` | `idea`, `meeting`, `braindump`, `other` |
| `audio_local_path` | `TEXT` | Path file `.m4a` di perangkat (tidak disinkronkan ke cloud) |
| `duration_seconds` | `INTEGER` | Durasi rekaman dalam detik |
| `transcript` | `TEXT` | Teks transkrip lengkap |
| `summary` | `TEXT` | Ringkasan eksekutif (2–3 kalimat) |
| `key_points_json` | `TEXT` | Array JSON string poin penting |
| `ai_status` | `TEXT` | `pending`, `processing`, `completed`, `failed` |
| `created_at` | `DATETIME` | Waktu dibuat |
| `updated_at` | `DATETIME` | Waktu terakhir diubah (untuk resolusi konflik sync) |
| `is_synced` | `BOOLEAN` | Penanda sinkronisasi ke Supabase |

### Tabel `action_items`
| Kolom | Tipe | Keterangan |
| :--- | :--- | :--- |
| `id` | `TEXT (UUID)` | Primary Key |
| `note_id` | `TEXT (UUID)` | Foreign Key ke `notes.id` (Cascade Delete) |
| `task` | `TEXT` | Deskripsi tugas (diawali kata kerja) |
| `priority` | `TEXT` | `high`, `medium`, `low` |
| `due_date_hint` | `TEXT (Nullable)` | Petunjuk waktu yang disebut di audio |
| `is_completed` | `BOOLEAN` | Status selesai (`false` default) |
| `updated_at` | `DATETIME` | Waktu terakhir diubah |

---

## 6. Kontrak Output AI (Structured JSON Schema)

Prompt sistem harus menginstruksikan AI agar **selalu** membalas dalam format JSON valid tanpa teks tambahan, serta memahami konteks bahasa Indonesia sehari-hari dan istilah bahasa Inggris (*code-switching*).

```json
{
  "title": "Rencana Fitur Login & Sync VoxBrief",
  "category": "meeting",
  "transcript": "Oke jadi untuk minggu ini kita fokus benerin flow recording dulu...",
  "summary": "Diskusi memprioritaskan penyelesaian alur perekaman audio lokal minggu ini, diikuti integrasi Gemini Flash untuk ekstraksi to-do otomatis.",
  "key_points": [
    "Fokus utama minggu ini adalah stabilitas audio recorder format m4a.",
    "Penyimpanan audio tetap lokal untuk menjaga biaya nol rupiah."
  ],
  "action_items": [
    {
      "task": "Implementasi audio recorder dengan format m4a di Flutter",
      "priority": "high",
      "due_date_hint": "Minggu ini"
    },
    {
      "task": "Buat prompt JSON schema untuk Gemini Flash",
      "priority": "medium",
      "due_date_hint": null
    }
  ]
}
```

---

## 7. Non-Functional Requirements & Edge Cases

1. **Keamanan Repository Portfolio:** API Key tidak boleh di-*hardcode* di source code. Pengguna memasukkan key melalui halaman Settings (disimpan di `flutter_secure_storage`) atau via `--dart-define` saat build lokal.
2. **Penanganan Error & Edge Cases:**
   - **Izin Mikrofon Ditolak:** Tampilkan dialog penjelasan dan tombol shortcut ke App Settings.
   - **Rekaman Terlalu Pendek (< 2 detik) / Hening:** Beri peringatan dan batalkan proses AI agar tidak membuang kuota request.
   - **Rate Limit (429) / Timeout:** Simpan status `failed` dengan pesan yang jelas dan sediakan tombol *Retry* (serta opsi pindah ke provider cadangan: Gemini ↔ Groq).
   - **Audio Panjang:** Jika ukuran file mendekati batas payload free tier, tampilkan estimasi durasi aman (rekomendasi maks 15–20 menit per catatan untuk MVP).
3. **Performa:** Pembukaan aplikasi (*cold start*) < 1.5 detik karena seluruh data awal dimuat dari SQLite lokal.

---

## 8. Milestone Pengembangan (Roadmap MVP)

- **Fase 1 — Fondasi & Local Recorder:** Setup project Flutter, konfigurasi `drift` (SQLite), fitur rekam & putar ulang audio `.m4a`.
- **Fase 2 — Integrasi AI & Parser:** Implementasi service Gemini Flash & Groq (BYOK), *structured JSON parsing*, dan penanganan *offline queue / retry*.
- **Fase 3 — UI/UX & Manajemen To-Do:** Halaman detail catatan, checklist interaktif, tab "Semua Tugas", pencarian lokal, dan *Export/Share Markdown*.
- **Fase 4 — Optional Sync & Polish:** Integrasi Supabase Free Tier (Auth + Sync teks/JSON), *dark mode*, unit test untuk parser/repository, dan dokumentasi README untuk portfolio.
