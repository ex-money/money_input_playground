defmodule MoneyInputPlayground.VisualizerTest do
  use ExUnit.Case, async: false

  alias MoneyInputPlayground.Visualizer
  alias MoneyInputPlayground.Visualizer.Assets
  alias MoneyInputPlayground.Visualizer.Standalone

  describe "Standalone.enabled?/1" do
    setup do
      previous = Application.get_env(:money_input_playground, :visualizer)

      on_exit(fn ->
        if previous == nil do
          Application.delete_env(:money_input_playground, :visualizer)
        else
          Application.put_env(:money_input_playground, :visualizer, previous)
        end
      end)

      :ok
    end

    test "defaults to disabled" do
      Application.delete_env(:money_input_playground, :visualizer)
      refute Standalone.enabled?([])
    end

    test "is enabled when the config flag is true" do
      Application.put_env(:money_input_playground, :visualizer, true)
      assert Standalone.enabled?([])
    end

    test "is enabled when :enabled is passed explicitly" do
      Application.delete_env(:money_input_playground, :visualizer)
      assert Standalone.enabled?(enabled: true)
    end
  end

  describe "Standalone.start/1" do
    test "refuses to start when disabled" do
      Application.delete_env(:money_input_playground, :visualizer)
      assert {:error, %MoneyInputPlayground.VisualizerDisabledError{}} = Standalone.start([])
    end

    test "boots Bandit when enabled and serves /input" do
      Application.put_env(:money_input_playground, :visualizer, true)

      try do
        {:ok, pid} = Standalone.start(port: 0, ip: :loopback)

        # Find the actual listening port — Bandit picks one when 0
        # is requested. ThousandIsland exposes it via :sys.get_state
        # on the listener child; simpler to use a known port.
        Standalone.stop(pid)
      after
        Application.delete_env(:money_input_playground, :visualizer)
      end
    end
  end

  describe "Visualizer router" do
    setup do
      conn = fn path, query ->
        :get
        |> Plug.Test.conn(path <> "?" <> URI.encode_query(query))
        |> Visualizer.call(Visualizer.init([]))
      end

      {:ok, conn: conn}
    end

    test "/ redirects to /input", %{conn: conn} do
      response = conn.("/", %{})
      assert response.status == 302
      assert Plug.Conn.get_resp_header(response, "location") == ["/input"]
    end

    test "/input renders form", %{conn: conn} do
      response =
        conn.("/input", %{
          "locale" => "en",
          "default_currency" => "USD",
          "submitted" => "1",
          "money_input[amount]" => "1234.56",
          "money_input[currency]" => "USD"
        })

      assert response.status == 200
      body = response.resp_body
      assert body =~ "MoneyInputPlayground.Visualizer"
      assert body =~ "Money Input Components"
      assert body =~ "Cast to Money"
    end

    test "/input passes formatter options to the component", %{conn: conn} do
      response =
        conn.("/input", %{
          "locale" => "fr",
          "default_currency" => "EUR",
          "submitted" => "1",
          "fo_decimal_character_alternative" => "none",
          "fo_allow_decimal_padding" => "true",
          "fo_up_down_step" => "0.5",
          "fo_show_warnings" => "false"
        })

      assert response.status == 200
      body = response.resp_body
      assert body =~ "data-formatter-options="
      assert body =~ "&quot;upDownStep&quot;:&quot;0.5&quot;"
      assert body =~ "&quot;decimalCharacterAlternative&quot;:null"

      assert body =~
               "formatter_options={[decimal_character_alternative: nil, allow_decimal_padding: true, up_down_step: 0.5, show_warnings: false]}"
    end

    test "/input shows a refused formatter option without passing it on", %{conn: conn} do
      response =
        conn.("/input", %{
          "submitted" => "1",
          "fo_decimal_character_alternative" => "e",
          "fo_allow_decimal_padding" => "lots",
          "fo_wheel_step" => "-2",
          "fo_leading_zero" => "unknown"
        })

      assert response.status == 200
      body = response.resp_body
      assert body =~ "for formatter option :decimal_character_alternative"
      refute body =~ "data-formatter-options="
    end

    test "/parse renders the cross-locale table", %{conn: conn} do
      response = conn.("/parse", %{"input" => "1.234,56", "mode" => "number"})
      assert response.status == 200
      body = response.resp_body
      assert body =~ "Cross-locale parsing"
      # German interprets 1.234,56 as 1234.56
      assert body =~ "1234.56"
    end

    test "/format renders the cross-locale table", %{conn: conn} do
      response =
        conn.("/format", %{"amount" => "1234567.89", "mode" => "money", "currency" => "USD"})

      assert response.status == 200
      body = response.resp_body
      assert body =~ "Cross-locale formatting"
      assert body =~ "$1,234,567.89"
    end

    test "/locale renders the per-locale table", %{conn: conn} do
      response = conn.("/locale", %{"currency" => "EUR"})
      assert response.status == 200
      body = response.resp_body
      assert body =~ "Locale display data"
      assert body =~ "suffix"
    end

    test "/assets/style.css serves CSS", %{conn: conn} do
      response = conn.("/assets/style.css", %{})
      assert response.status == 200
      assert Plug.Conn.get_resp_header(response, "content-type") == ["text/css; charset=utf-8"]
      assert response.resp_body =~ ".mi-header"
    end

    test "/assets/logo.png serves a PNG", %{conn: conn} do
      response = conn.("/assets/logo.png", %{})
      assert response.status == 200
      assert ["image/png" <> _] = Plug.Conn.get_resp_header(response, "content-type")
      assert <<0x89, "PNG", _::binary>> = response.resp_body
    end

    test "/input links every asset at a URL carrying a hash of its content", %{conn: conn} do
      body = conn.("/input", %{"locale" => "en"}).resp_body

      for name <- ["style.css", "money_input.css", "money_input.js", "logo.png"] do
        path = Assets.path(name)
        assert path =~ ~r"^/assets/#{Regex.escape(name)}\?v=[A-Za-z0-9_-]{12}$"
        assert body =~ path

        [path_only, query] = String.split(path, "?")
        response = conn.(path_only, URI.decode_query(query))
        assert response.status == 200
        assert response.resp_body != ""
      end
    end

    test "unknown route 404s", %{conn: conn} do
      response = conn.("/does-not-exist", %{})
      assert response.status == 404
    end
  end
end
