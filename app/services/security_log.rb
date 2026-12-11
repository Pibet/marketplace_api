# Log peristiwa keamanan dalam format key=value yang mudah dibaca.
# Semua nilai melewati filter_parameters, jadi password/token/jti
# tercetak sebagai [FILTERED] walaupun tidak sengaja dikirim ke sini.
module SecurityLog
  def self.info(event, **data)
    write(:info, event, data)
  end

  def self.warn(event, **data)
    write(:warn, event, data)
  end

  def self.write(level, event, data)
    filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
    safe = filter.filter(data.transform_keys(&:to_s))
    pairs = safe.map { |key, value| "#{key}=#{value}" }.join(" ")
    Rails.logger.public_send(level, "[security] event=#{event} #{pairs}".strip)
  end
end
