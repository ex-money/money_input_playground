import Config

# The playground never converts between currencies, so ex_money's
# exchange rate retriever is not started. Leaving the option unset
# starts it and logs a deprecation warning at boot.
config :ex_money, auto_start_exchange_rate_service: false

import_config "#{config_env()}.exs"
