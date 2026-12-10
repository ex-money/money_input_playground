defmodule MoneyInputPlayground.Router do
  @moduledoc """
  Top-level router for the deployed app.

  The playground is deprecated: its pages are part of the Localize playground.
  The favicon, `robots.txt` and the health check stay, and every other
  path serves `MoneyInputPlayground.Deprecation.page/1`, which moves the
  browser to the matching Localize playground page after ten seconds.

  """

  use Plug.Router

  plug(:match)
  plug(:dispatch)

  # Browsers fetch /favicon.ico unprompted. Serve the
  # `money` library's logo PNG — modern browsers accept PNG
  # content at that path and render it as the tab icon.
  get "/favicon.ico" do
    serve_logo(conn)
  end

  # iOS Safari fetches /apple-touch-icon.png (and the
  # -precomposed variant on older iOS) unprompted when a user
  # adds the page to their home screen. The source logo is 1200×1200;
  # iOS downscales to whatever it needs (typically 180×180).
  get "/apple-touch-icon.png" do
    serve_logo(conn)
  end

  get "/apple-touch-icon-precomposed.png" do
    serve_logo(conn)
  end

  defp serve_logo(conn) do
    conn
    |> put_resp_content_type("image/png")
    |> put_resp_header("cache-control", "public, max-age=31536000, immutable")
    |> send_resp(200, MoneyInputPlayground.Visualizer.Assets.logo_png())
  end

  # Discourage well-behaved crawlers from cataloguing every
  # possible locale × currency permutation.
  get "/robots.txt" do
    conn
    |> put_resp_content_type("text/plain")
    |> send_resp(200, "User-agent: *\nDisallow: /\n")
  end

  # Lightweight health endpoint for fly.io's TCP/HTTP health
  # checks. Plain text, status 200, no allocation.
  get "/healthz" do
    conn
    |> put_resp_content_type("text/plain")
    |> send_resp(200, "ok")
  end

  # Everything else serves the deprecation page.
  match _ do
    MoneyInputPlayground.Deprecation.page(conn)
  end
end
