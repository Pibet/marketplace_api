# Evidence Milestone 1 — TP16 Rails API Aman dengan PostgreSQL

**Nama:** ...  **NIM:** ...  **Kelas:** ...
**Repository:** https://github.com/USERNAME/marketplace_api
**Video demo:** (link Google Drive/YouTube unlisted)

---

## 1. Repository & commit  *(Evidence/demo)*
- Link repo: ...
- Screenshot halaman *Commits* di GitHub (8 commit bertahap).
- Catatan: `config/master.key` dan `.env` tidak di-commit (tunjukkan `.gitignore`).

## 2. Kontrak API — OpenAPI  *(Kontrak + CRUD — 2 poin)*
- File: `swagger/v1/swagger.yaml` (dihasilkan otomatis oleh Rswag dari request spec).
- Screenshot Swagger UI `/api-docs` yang menampilkan semua tag: Authentication, Sessions, API Developers, Products, Orders.
- Tabel endpoint (salin dari README).

## 3. CRUD endpoint  *(Kontrak + CRUD)*
| Operasi | Endpoint | Status sukses |
|---|---|---|
| Create | POST /api/v1/products | 201 |
| Read | GET /api/v1/products, GET /api/v1/products/{id} | 200 |
| Update | PATCH /api/v1/products/{id} | 200 |
| Delete | DELETE /api/v1/products/{id} | 204 |

Screenshot satu contoh request/response untuk tiap operasi (dari Swagger atau demo).

## 4. ERD, migration & constraint  *(Data integrity — 2 poin)*
- Gambar: `docs/ERD.png`
- Constraint penting:
  - `NOT NULL` pada kolom wajib; `FOREIGN KEY` di semua relasi
  - `UNIQUE`: `api_developers.name`, `api_sessions.jti`, `(products.api_developer_id, name)`, `(order_items.order_id, product_id)`
  - `CHECK`: `price >= 0`, `stock >= 0`, `quantity > 0`, `status IN ('placed','cancelled')`
  - `order_items.product_id` RESTRICT: produk yang sudah dipesan tidak bisa dihapus (API → 409)
- Screenshot `db/schema.rb` bagian `check_constraint`.

## 5. Transaction / rollback  *(Data integrity)*
- `Orders::PlaceOrder`: membuat order, item, dan mengurangi stok dalam **satu transaksi** dengan row lock (`FOR UPDATE`).
- Bukti: tes `ROLLS BACK everything when a later item has insufficient stock`
  (stok produk pertama sempat berkurang, lalu kembali ke nilai awal; order tidak tersimpan).
- Bukti di demo: langkah "ROLLBACK: beli 99" → 422, stok tetap.

## 6. Authentication & authorization / object ownership  *(Security — 2 poin)*
- Password di-hash BCrypt (`has_secure_password`), panjang minimal 15.
- JWT HS256: iss, aud, exp, dan jti diverifikasi; token terikat ke baris `api_sessions` → logout langsung mencabut token.
- Ownership: semua query lewat `current_api_developer.products/orders/api_sessions`, sehingga data milik orang lain → **404**.
- Rate limit login: 10 kali per 3 menit.
- Pesan login gagal sama untuk nama salah dan password salah.
- Swagger UI tidak dibuka di production kecuali `ENABLE_API_DOCS=1`.

## 7. Contoh error contract  *(Security / Kontrak)*
Tempel 3–4 contoh JSON (401, 404, 422 validation, 422 insufficient_stock). Referensi: `docs/ERROR_CONTRACT.md`.

## 8. Log tersanitasi  *(Security)*
- `config/initializers/filter_parameter_logging.rb`: password, token, jti, authorization → `[FILTERED]`.
- Screenshot potongan `log/development.log` (baris `Parameters:` dengan `[FILTERED]` dan baris `[security] event=...`).
- Tes `spec/requests/log_sanitization_spec.rb` memastikan password dan JWT tidak tertulis di log.

## 9. Model & request tests  *(Tests — 2 poin)*
- Screenshot `bundle exec rspec` (jumlah examples, 0 failures).
- Cakupan: model (validasi + constraint DB), service (JWT, transaksi), request (CRUD, 401/404/409/422), security (token diubah, token kedaluwarsa, token dipakai lagi setelah logout, akses antar-developer), log.

## 10. Demo singkat  *(Evidence/demo — 2 poin)*
- Link video (2–4 menit): tes hijau → `ruby script/demo.rb` → Swagger Authorize flow.
