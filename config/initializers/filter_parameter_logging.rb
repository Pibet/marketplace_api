# LOG TERSANITASI
# Nilai dari parameter yang namanya cocok dengan daftar ini akan dicatat
# sebagai [FILTERED] di log Rails (termasuk password login, token, jti).
# Baris pertama adalah bawaan Rails 8; baris kedua tambahan untuk API ini.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc,
  :authorization, :jti, :password_digest
]
