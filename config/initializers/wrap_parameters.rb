# Matikan "params wrapping" otomatis Rails supaya kontrak API tegas:
# klien WAJIB mengirim { "product": { ... } }, { "order": { ... } }, dst.
# Body tanpa pembungkus akan dijawab 400 bad_request (lihat error contract).
ActiveSupport.on_load(:action_controller) do
  wrap_parameters format: []
end
