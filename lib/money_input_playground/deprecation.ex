defmodule MoneyInputPlayground.Deprecation do
  @moduledoc """
  The page every path of this app now serves.

  The money input playground is deprecated: its pages are part of the
  Localize playground, and this app will be deleted on December 31,
  2026. The page says so, then after ten seconds moves the browser to
  the matching page of the Localize playground.

  A page path of this app moves to the same path there, with its query
  string, since the Localize playground redirects each of them to its new
  page and keeps the query. The root, and any path this app never
  served, moves to the Money input page.

  """

  import Plug.Conn

  @playground "https://playground.elixir-localize.com"
  @delay_seconds 10
  @deletion_date "December 31, 2026"
  @section "/inputs/money"
  @moved_paths ["/input", "/parse", "/format", "/locale"]

  @doc """
  Sends the deprecation page.

  ### Arguments

  * `conn` is the `Plug.Conn` of the request.

  ### Returns

  * The conn, with the page sent as a 200 response.

  """
  @spec page(Plug.Conn.t()) :: Plug.Conn.t()
  def page(conn) do
    conn
    |> put_resp_content_type("text/html")
    |> put_resp_header("cache-control", "no-store")
    |> send_resp(200, html(target(conn)))
  end

  @doc """
  Returns the Localize playground URL a request moves to.

  ### Arguments

  * `conn` is the `Plug.Conn` of the request.

  ### Returns

  * The absolute URL, as a string.

  ### Examples

      iex> MoneyInputPlayground.Deprecation.target(Plug.Test.conn(:get, "/parse?mode=money"))
      "https://playground.elixir-localize.com/parse?mode=money"

      iex> MoneyInputPlayground.Deprecation.target(Plug.Test.conn(:get, "/assets/style.css"))
      "https://playground.elixir-localize.com/inputs/money"

  """
  @spec target(Plug.Conn.t()) :: String.t()
  def target(%Plug.Conn{request_path: path, query_string: query}) when path in @moved_paths do
    @playground <> path <> query_suffix(query)
  end

  def target(%Plug.Conn{request_path: "/", query_string: query}) do
    @playground <> @section <> query_suffix(query)
  end

  def target(%Plug.Conn{}) do
    @playground <> @section
  end

  defp query_suffix("") do
    ""
  end

  defp query_suffix(query) do
    "?" <> query
  end

  defp html(target) do
    escaped = Plug.HTML.html_escape(target)

    """
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <meta name="robots" content="noindex">
        <meta http-equiv="refresh" content="#{@delay_seconds}; url=#{escaped}">
        <title>Money input playground has moved</title>
        <style>
          * { box-sizing: border-box; }
          body { margin: 0; min-height: 100vh; display: grid; place-items: center; padding: 1.5rem; font-family: system-ui, sans-serif; line-height: 1.5; color: #1f2933; background: #f5f7fa; }
          main { max-inline-size: 36rem; padding: 2rem; border: 1px solid #d9e2ec; border-radius: 0.5rem; background: #fff; }
          h1 { margin-block: 0 1rem; font-size: 1.5rem; }
          p { margin-block: 0 0.75rem; }
          a { color: #2563eb; overflow-wrap: anywhere; }
          @media (prefers-color-scheme: dark) {
            body { color: #e4e7eb; background: #111827; }
            main { border-color: #374151; background: #1f2937; }
            a { color: #93c5fd; }
          }
        </style>
      </head>
      <body>
        <main>
          <h1>This playground is deprecated</h1>
          <p>The money input playground will be deleted on #{@deletion_date}. Its pages are now part of the Localize playground.</p>
          <p>You will be taken there in #{@delay_seconds} seconds: <a href="#{escaped}">#{escaped}</a></p>
        </main>
      </body>
    </html>
    """
  end
end
