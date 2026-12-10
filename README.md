# MoneyInputPlayground

A deployable web app that demonstrates the [`ex_money_input`](https://hexdocs.pm/ex_money_input) components: locale-aware number and money inputs, parsing, formatting and locale data, across every locale and currency. The live instance runs at [elixir-money-input.fly.dev](https://elixir-money-input.fly.dev).

## What it is

The app is a small Plug application around `MoneyInputPlayground.Visualizer`, a `Plug.Router` with four tabs:

* **`/input`** — the `<.money_input>` and `<.currency_picker>` components, live. Pick a locale and currency, set the `:formatter_options` the hook passes to AutoNumeric, type a value and submit to see the parsed `Decimal` or `Money`, the canonical wire form and the validator results.

* **`/parse`** — one input string parsed in every locale, side by side.

* **`/format`** — one value formatted in every locale, side by side.

* **`/locale`** — the per-locale display data the hook reads: separators, digit system and currency symbol position.

The rest of the app is the wrapper that serves it:

* **`MoneyInputPlayground.Application`** — supervises a Bandit listener.

* **`MoneyInputPlayground.Router`** — serves the favicon, `robots.txt` and `/healthz`, and forwards everything else to the visualizer.

* **`MoneyInputPlayground.Visualizer.Assets`** — the visualizer's CSS, and the component CSS and JS hooks from `ex_money_input`'s `priv/static`, compiled into the BEAM. Each asset URL carries a hash of its content, so a deploy that changes an asset changes its URL.

* **`config/runtime.exs`** — reads `PORT` and `IP` from the environment and turns on the visualizer's `:visualizer` gate.

* **`Dockerfile`** and **`fly.toml`** — the Fly.io deployment.

## Local development

```bash
mix deps.get
```

```bash
mix run --no-halt
```

The server binds to `0.0.0.0:8080` by default; visit `http://localhost:8080`. `PORT` sets the port, and `IP` accepts `any` (the default, `0.0.0.0`) or `loopback` (`127.0.0.1`):

```bash
PORT=4001 IP=loopback mix run --no-halt
```

`mix run` does not reload code, so restart the server after a change.

## Tests

```bash
mix test
```

The suite drives every route with `Plug.Test`, without binding a socket. `config/test.exs` sets `start_server: false`, so `mix test` does not conflict with a server already on port 8080.

## Production deployment

```bash
fly deploy
```

The `Dockerfile` is a multi-stage release build on the toolchain of the CI lint row:

1. **Build stage** — `hexpm/elixir:1.20.5-erlang-29.2-debian-bookworm-20261123-slim`, with `git` for the `github:` dependency. Runs `mix deps.get --only prod`, `mix compile` and `mix release`.

2. **Runtime stage** — `debian:bookworm-20261123-slim` with `libstdc++6`, `openssl`, `libncurses5`, `libsctp1` (which OTP 29 loads at boot), `locales` and `ca-certificates`, and the release copied in.

There is no Node.js, asset pipeline or static-file directory: every asset is compiled into the BEAM.

`fly.toml` runs the app `elixir-money-input` in `iad` on a `shared-cpu-1x` machine with 512 MB, serving HTTPS on internal port 8080 with a `/healthz` check every 15 seconds. Machines stop when idle and start on the next request.

## Dependency on ex_money_input

The app depends on `{:ex_money_input, github: "ex-money/money_input"}`, because `:formatter_options` arrives in ex_money_input 0.4.0, which is not yet on hex. It moves to `{:ex_money_input, "~> 0.4"}` once 0.4.0 is published. The Docker build and CI resolve the `github:` dependency; a `path:` dependency on a sibling checkout would break both.

The [ex_money_input integration guide](https://hexdocs.pm/ex_money_input/integration.html) describes the components the visualizer renders.

## Routes

| Path | Served by |
|---|---|
| `/favicon.ico`, `/apple-touch-icon.png` | the Money logo PNG |
| `/robots.txt` | `User-agent: *` and `Disallow: /` |
| `/healthz` | plain `ok`, for the Fly.io health check |
| everything else | `MoneyInputPlayground.Visualizer` |

## License

Apache 2.0; see [LICENSE.md](https://github.com/ex-money/money_input_playground/blob/main/LICENSE.md).
