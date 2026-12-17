# Katalog Promo Mandiri – versi GitHub Pages + Supabase

Frontend statis (GitHub Pages) + database, login, dan penyimpanan logo di Supabase.
Antarmuka dashboard Supabase bisa berubah; bila nama menu berbeda, cari menu yang setara.

## 1. Siapkan Supabase
1. Daftar di supabase.com, buat **New project** (catat password database, simpan aman).
2. Buka **SQL Editor → New query**, tempel seluruh isi `supabase.sql`, klik **Run**. Jalankan hanya sekali.
3. **Authentication → Users → Add user** (centang auto-confirm): isi email dan password admin.
4. Di SQL Editor jalankan (ganti emailnya):
   ```sql
   insert into admins (user_id) select id from auth.users where email = 'EMAIL_ADMIN_ANDA';
   ```
   Hanya user yang ada di tabel `admins` yang bisa mengubah data. Untuk admin tambahan, ulangi langkah 3–4.
5. Disarankan: matikan pendaftaran publik di pengaturan Authentication (Sign In / Providers → nonaktifkan "Allow new users to sign up").

## 2. Isi konfigurasi
Di **Project Settings → API**, salin **Project URL** dan **anon/publishable key** ke `config.js`.
Gunakan HANYA anon/publishable key. Jangan pernah menaruh `service_role` key di repo.
Keamanan data dijaga oleh aturan RLS di `supabase.sql`, bukan oleh kerahasiaan key.

## 3. Coba di komputer
Jangan buka lewat file://. Di VS Code pasang ekstensi **Live Server**, klik kanan `index.html → Open with Live Server`
(atau jalankan `python -m http.server 8000` lalu buka http://localhost:8000).
Login admin di `admin.html` memakai email dan password dari langkah 1.3.

## 4. Logo
Simpan logo di `assets/img/logo-mandiri.png` (atau ubah `BRAND_LOGO` di `config.js`). Gunakan logo resmi sesuai pedoman identitas Bank Mandiri.

## 5. Publikasikan di GitHub Pages
```
git init
git add .
git commit -m "Versi awal"
git branch -M main
git remote add origin https://github.com/USERNAME/NAMA-REPO.git
git push -u origin main
```
Di GitHub: **Settings → Pages → Deploy from a branch → main / (root) → Save**.
Alamat: `https://USERNAME.github.io/NAMA-REPO/` dan admin di `.../admin.html`.
Catatan: GitHub Pages pada repo privat memerlukan paket tertentu; periksa ketentuan GitHub terbaru.

## Keamanan
- Pengunjung hanya bisa membaca promo yang aktif dan sedang berlaku (diatur di database).
- Tambah/ubah/hapus promo, area, kategori, dan logo hanya untuk user di tabel `admins`.
- Upload logo dibatasi JPG/PNG/WEBP maks. 2 MB di sisi server (bucket).
- Area/kategori yang masih dipakai promo tidak bisa dihapus (foreign key).
- Halaman `admin.html` terlihat publik, tetapi tanpa login tidak bisa membaca atau mengubah apa pun.

## Struktur
index.html (katalog) · admin.html (login + CRUD) · config.js · common.js · supabase.sql · assets/
