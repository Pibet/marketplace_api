# Jika test environment tidak bisa membaca jwt_secret dari credentials
# (misalnya di CI tanpa master.key), pakai secret ACAK yang hanya hidup
# selama proses test berjalan. Tidak ada secret yang ditulis ke repo.
if ENV["JWT_SECRET"].blank? && Rails.application.credentials.jwt_secret.blank?
  ENV["JWT_SECRET"] = SecureRandom.hex(64)
end
