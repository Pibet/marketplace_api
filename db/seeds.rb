# Membuat 2 developer + beberapa produk untuk demo.
# Password TIDAK ditulis di sini; ambil dari environment variable:
#
#   Bash/WSL : SEED_PASSWORD="passwordpanjangminimal15" bin/rails db:seed
#   PowerShell: $env:SEED_PASSWORD="passwordpanjangminimal15"; bin/rails db:seed
password = ENV["SEED_PASSWORD"].to_s
abort "Set SEED_PASSWORD (minimal 15 karakter) sebelum db:seed" if password.length < 15

seller = ApiDeveloper.find_or_create_by!(name: "marketplace_frontend") do |d|
  d.password = password
end

buyer = ApiDeveloper.find_or_create_by!(name: "marketplace_partner") do |d|
  d.password = password
end

[
  { name: "Kopi Arabika Gayo 250g", description: "Biji kopi sangrai medium", price: 85_000, stock: 20 },
  { name: "Teh Hijau Premium", description: "Isi 25 kantong", price: 30_000, stock: 50 },
  { name: "Gula Aren Cair 500ml", description: nil, price: 42_500, stock: 15 }
].each do |attrs|
  seller.products.find_or_create_by!(name: attrs[:name]) do |p|
    p.assign_attributes(attrs)
  end
end

buyer.products.find_or_create_by!(name: "Bolu Pandan") do |p|
  p.assign_attributes(description: "Produk milik developer kedua", price: 55_000, stock: 5)
end

puts "Seed selesai: #{ApiDeveloper.count} developer, #{Product.count} produk."
