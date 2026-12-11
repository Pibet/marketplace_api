# Marketplace API — Milestone TP16 (Rails API Aman dengan PostgreSQL)

REST API Ruby on Rails 8.1 + PostgreSQL dengan:

- **Autentikasi JWT** (HS256, 30 menit) yang terhubung ke tabel `api_sessions`, jadi logout langsung mencabut token
- **CRUD produk** dengan *object ownership*: developer hanya bisa mengelola produknya sendiri
- **Order bertransaksi**: membuat order sekaligus mengurangi stok. Jika satu item gagal, semuanya di-rollback
- **Integritas data**: constraint `NOT NULL`, `UNIQUE`, `CHECK`, dan `FOREIGN KEY` di PostgreSQL
- **Error contract** yang seragam ([docs/ERROR_CONTRACT.md](docs/ERROR_CONTRACT.md))
- **Log tersanitasi**: password, token, jti, dan authorization tercatat sebagai `[FILTERED]`
- **OpenAPI/Swagger** yang dihasilkan dari request spec (Rswag), tersedia di `/api-docs`
- **Tes**: model spec, service spec, request spec, security spec, dan log spec

## Endpoint

| Method | Path | Auth | Keterangan |
|---|---|---|---|
| POST | `/api/v1/api_sessions` | publik | Login, mengembalikan JWT |
| GET | `/api/v1/api_sessions` | JWT | Session milik sendiri |
| GET / DELETE | `/api/v1/api_sessions/{id}` | JWT | Lihat atau cabut session sendiri |
| DELETE | `/api/v1/api_sessions/logout` | JWT | Logout |
| GET | `/api/v1/api_developers`, `/{id}` | JWT | Akun sendiri |
| GET / POST | `/api/v1/products` | JWT | Daftar (paginasi) / buat produk |
| GET / PATCH / DELETE | `/api/v1/products/{id}` | JWT | Kelola produk sendiri |
| GET / POST | `/api/v1/orders` | JWT | Daftar / buat order (transaksi) |
| GET | `/api/v1/orders/{id}` | JWT | Detail order sendiri |
| PATCH | `/api/v1/orders/{id}/cancel` | JWT | Batalkan order, stok kembali (transaksi) |

## ERD

![ERD](docs/ERD.png)

## Menjalankan

```bash
bundle install
bin/rails db:prepare
SEED_PASSWORD="minimal15karakter!!" bin/rails db:seed
bin/rails server            # Swagger: http://localhost:3000/api-docs
bundle exec rspec           # menjalankan semua tes
RSWAG_DRY_RUN=0 bundle exec rake rswag:specs:swaggerize   # regenerasi swagger.yaml
```

Secret JWT disimpan di Rails encrypted credentials (`jwt_secret`) atau di env `JWT_SECRET`.
`config/master.key` **tidak** di-commit.
