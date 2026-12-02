# Sign in with Steam sends Steam a return URL built from the request's host. When Rails checks
# hosts (config.hosts, set in development, including boxes.fretts.io), OmniAuth accepts the same
# ones, so a forged Host header can't send Steam's answer to another site.
hosts = Rails.application.config.hosts
if hosts.any?
  OmniAuth.config.allowed_hosts = hosts.map do |host|
    case host
    when IPAddr then /\[?[0-9a-f.:]+\]?/i # Rails has already checked the address is in range.
    when Regexp then host
    when /\A\./ then /(?:.+\.)?#{Regexp.escape(host.delete_prefix("."))}/i
    else host.to_s
    end
  end
end
