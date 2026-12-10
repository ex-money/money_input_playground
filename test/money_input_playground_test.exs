defmodule MoneyInputPlaygroundTest do
  use ExUnit.Case, async: true

  import Plug.Test
  import Plug.Conn

  @opts MoneyInputPlayground.Router.init([])

  doctest MoneyInputPlayground.Deprecation

  describe "host-level routes" do
    test "GET /favicon.ico returns the money logo PNG" do
      conn = conn(:get, "/favicon.ico") |> MoneyInputPlayground.Router.call(@opts)

      assert conn.status == 200
      assert ["image/png" <> _] = get_resp_header(conn, "content-type")
      assert <<0x89, "PNG", _::binary>> = conn.resp_body
    end

    test "GET /robots.txt disallows everything" do
      conn = conn(:get, "/robots.txt") |> MoneyInputPlayground.Router.call(@opts)

      assert conn.status == 200
      assert conn.resp_body =~ "Disallow: /"
    end

    test "GET /healthz returns ok" do
      conn = conn(:get, "/healthz") |> MoneyInputPlayground.Router.call(@opts)

      assert conn.status == 200
      assert conn.resp_body == "ok"
    end
  end

  describe "deprecation page" do
    @moved [
      {"/", "/inputs/money"},
      {"/input", "/input"},
      {"/parse", "/parse"},
      {"/format", "/format"},
      {"/locale", "/locale"}
    ]

    for {path, target} <- @moved do
      test "GET #{path} says the playground is deprecated and moves to #{target}" do
        conn = conn(:get, unquote(path)) |> MoneyInputPlayground.Router.call(@opts)
        url = "https://playground.elixir-localize.com" <> unquote(target)

        assert conn.status == 200
        assert get_resp_header(conn, "content-type") == ["text/html; charset=utf-8"]
        assert conn.resp_body =~ "This playground is deprecated"
        assert conn.resp_body =~ "will be deleted on December 31, 2026"
        assert conn.resp_body =~ ~s(<meta http-equiv="refresh" content="10; url=#{url}">)
        assert conn.resp_body =~ ~s(<a href="#{url}">)
      end
    end

    test "keeps the query string of a page path" do
      conn =
        conn(:get, "/parse?mode=money&amount=1%2C5")
        |> MoneyInputPlayground.Router.call(@opts)

      assert conn.resp_body =~
               "url=https://playground.elixir-localize.com/parse?mode=money&amp;amount=1%2C5\""
    end

    test "moves an unknown path to the Money input page without its query" do
      conn = conn(:get, "/assets/style.css?v=1") |> MoneyInputPlayground.Router.call(@opts)

      assert conn.resp_body =~ "url=https://playground.elixir-localize.com/inputs/money\""
    end

    test "escapes a hostile query string" do
      conn =
        conn(:get, "/input?a=%22%3E%3Cscript%3E")
        |> Map.put(:query_string, ~s(a="><script>))
        |> MoneyInputPlayground.Router.call(@opts)

      refute conn.resp_body =~ "<script>"
      assert conn.resp_body =~ "a=&quot;&gt;&lt;script&gt;"
    end

    test "answers other methods too" do
      conn = conn(:post, "/parse") |> MoneyInputPlayground.Router.call(@opts)

      assert conn.status == 200
      assert conn.resp_body =~ "This playground is deprecated"
    end
  end
end
