# Error Contract

Semua error API memakai bentuk JSON yang sama:

```json
{
  "error": {
    "code": "validation_failed",
    "message": "Validation failed",
    "details": { "price": ["must be greater than or equal to 0"] }
  }
}
```

- `code`: kode tetap yang bisa dicek oleh program klien
- `message`: penjelasan untuk manusia
- `details`: opsional, hanya muncul jika ada info tambahan

| HTTP | code | Kapan terjadi |
|---|---|---|
| 400 | `bad_request` | Body tidak memakai pembungkus yang benar, misalnya `product` tidak ada |
| 400 | `invalid_json` | Body bukan JSON yang valid |
| 401 | `unauthorized` | Token tidak ada, salah, kedaluwarsa, sudah logout, atau login gagal |
| 404 | `not_found` | Data tidak ada **atau milik developer lain** (sengaja disamarkan) |
| 409 | `conflict` | Data duplikat, atau produk masih dipakai di order |
| 409 | `invalid_state` | Order yang sudah dibatalkan dibatalkan lagi |
| 422 | `validation_failed` | Validasi model gagal (lihat `details`) |
| 422 | `constraint_violation` | Constraint database menolak data |
| 422 | `invalid_items` | Item order kosong atau quantity tidak valid |
| 422 | `insufficient_stock` | Stok kurang; seluruh order di-rollback |
| 429 | `rate_limited` | Terlalu banyak percobaan login (lebih dari 10 per 3 menit) |
| 500 | `internal_error` | Error tak terduga (hanya di production; detail tidak dibocorkan) |

## Contoh

**401, tanpa token**
```json
{ "error": { "code": "unauthorized", "message": "Authentication required" } }
```

**404, produk milik developer lain**
```json
{ "error": { "code": "not_found", "message": "Product not found" } }
```

**422, stok kurang (rollback)**
```json
{
  "error": {
    "code": "insufficient_stock",
    "message": "Insufficient stock for product 2",
    "details": { "product_id": 2, "requested": 5, "available": 1 }
  }
}
```

Implementasi ada di `app/controllers/concerns/api_error_handling.rb`.
