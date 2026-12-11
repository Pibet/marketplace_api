# Skrip demo end-to-end (dipakai untuk rekaman video demo).
# Hanya butuh Ruby, jalan di Windows/Mac/Linux.
#
#   1) Jalankan server:   bin/rails server
#   2) Terminal lain:
#        Bash      : DEMO_PASSWORD="password_seed_kamu" ruby script/demo.rb
#        PowerShell: $env:DEMO_PASSWORD="password_seed_kamu"; ruby script/demo.rb
#
# Token TIDAK pernah dicetak utuh (hanya 12 karakter awal) agar aman direkam.
require "net/http"
require "json"
require "uri"

BASE = ENV.fetch("BASE_URL", "http://localhost:3000")
PASSWORD = ENV["DEMO_PASSWORD"].to_s
abort "Set DEMO_PASSWORD dulu (password yang dipakai saat db:seed)." if PASSWORD.empty?

def call(method, path, token: nil, body: nil)
  uri = URI.join(BASE, path)
  klass = { get: Net::HTTP::Get, post: Net::HTTP::Post, patch: Net::HTTP::Patch,
            delete: Net::HTTP::Delete }.fetch(method)
  req = klass.new(uri)
  req["Content-Type"] = "application/json"
  req["Accept"] = "application/json"
  req["Authorization"] = "Bearer #{token}" if token
  req.body = body.to_json if body
  res = Net::HTTP.start(uri.host, uri.port) { |http| http.request(req) }
  parsed = res.body.to_s.empty? ? nil : JSON.parse(res.body)
  [res.code.to_i, parsed]
end

def step(title, expected, (status, body))
  mark = status == expected ? "OK " : "XX "
  puts "\n#{mark}#{title}"
  puts "   -> HTTP #{status} (harapan #{expected})"
  shown = body.is_a?(Hash) && body["token"] ? body.merge("token" => "#{body['token'][0, 12]}...") : body
  puts "   #{JSON.generate(shown)[0, 300]}" if shown
  [status, body]
end

def login(name)
  status, body = call(:post, "/api/v1/api_sessions",
                      body: { api_developer: { name: name, password: PASSWORD } })
  step("Login sebagai #{name}", 201, [status, body])
  body["token"]
end

puts "=== DEMO Marketplace API (#{BASE}) ==="

step("Akses tanpa token ditolak", 401, call(:get, "/api/v1/products"))
step("Login dengan password salah ditolak", 401,
     call(:post, "/api/v1/api_sessions",
          body: { api_developer: { name: "marketplace_frontend", password: "salah" } }))

seller = login("marketplace_frontend")
buyer = login("marketplace_partner")

_, product = step("Seller membuat produk (CREATE)", 201,
                  call(:post, "/api/v1/products", token: seller,
                       body: { product: { name: "Demo Kopi #{Time.now.to_i}", price: 50_000, stock: 5 } }))
pid = product["id"]

step("Seller melihat daftar produknya (READ)", 200, call(:get, "/api/v1/products", token: seller))
step("Seller mengubah harga (UPDATE)", 200,
     call(:patch, "/api/v1/products/#{pid}", token: seller, body: { product: { price: 55_000 } }))
step("Validasi: harga negatif ditolak (error contract)", 422,
     call(:patch, "/api/v1/products/#{pid}", token: seller, body: { product: { price: -1 } }))

step("OWNERSHIP: buyer mencoba mengubah produk seller", 404,
     call(:patch, "/api/v1/products/#{pid}", token: buyer, body: { product: { price: 1 } }))

_, order = step("Buyer membeli 2 produk (TRANSACTION)", 201,
                call(:post, "/api/v1/orders", token: buyer,
                     body: { order: { items: [{ product_id: pid, quantity: 2 }] } }))
step("Stok produk berkurang menjadi 3", 200, call(:get, "/api/v1/products/#{pid}", token: seller))

step("ROLLBACK: beli 99 (stok kurang) ditolak", 422,
     call(:post, "/api/v1/orders", token: buyer,
          body: { order: { items: [{ product_id: pid, quantity: 99 }] } }))
step("Stok tetap 3 (tidak ada perubahan setengah jadi)", 200,
     call(:get, "/api/v1/products/#{pid}", token: seller))

step("Seller tidak bisa hapus produk yang sudah dipesan", 409,
     call(:delete, "/api/v1/products/#{pid}", token: seller))
step("Buyer membatalkan order, stok kembali", 200,
     call(:patch, "/api/v1/orders/#{order['id']}/cancel", token: buyer))

step("Seller logout", 200, call(:delete, "/api/v1/api_sessions/logout", token: seller))
step("Token lama seller ditolak setelah logout", 401, call(:get, "/api/v1/products", token: seller))
call(:delete, "/api/v1/api_sessions/logout", token: buyer)

puts "\n=== Demo selesai ==="
