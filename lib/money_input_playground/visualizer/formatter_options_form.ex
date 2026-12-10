if Code.ensure_loaded?(Gettext.Backend) do
  defmodule MoneyInputPlayground.Visualizer.FormatterOptionsForm do
    @moduledoc false

    # The `:formatter_options` controls on the input page. Each
    # option of `Money.Input.FormatterOptions` is one control, sent
    # as the URL param `fo_<option>`. A blank control leaves the
    # option out. A value the form can send but the library refuses
    # (a letter as the decimal alternative, a negative step) is
    # passed on as typed, so the page shows what
    # `Money.Input.FormatterOptions.validate/1` says about it.

    use Localize.Message.Sigils, backend: MoneyInputPlayground.Gettext

    alias MoneyInputPlayground.Visualizer.Render

    @param_prefix "fo_"

    @controls [
      {:decimal_character_alternative, :character},
      {:allow_decimal_padding, :padding},
      {:always_allow_decimal_character, :boolean},
      {:caret_position_on_focus, {:enum, [:start, :end, :decimal_left, :decimal_right]}},
      {:select_on_focus, :boolean},
      {:select_number_only, :boolean},
      {:modify_value_on_wheel, :boolean},
      {:wheel_step, :step},
      {:modify_value_on_up_down_arrow, :boolean},
      {:up_down_step, :step},
      {:empty_input_behavior, {:enum, [:focus, :press, :always, :zero, :null]}},
      {:leading_zero, {:enum, [:allow, :deny, :keep]}},
      {:on_invalid_paste, {:enum, [:error, :ignore, :clamp, :truncate, :replace]}},
      {:show_only_numbers_on_focus, :boolean},
      {:show_warnings, :boolean}
    ]

    @padding_choices ["true", "false", "floats", "1", "2", "3", "4"]

    @doc """
    Returns the formatter options the params name, as a keyword
    list in the order of the controls.
    """
    def from_params(params) do
      Enum.flat_map(@controls, fn {option, kind} ->
        raw = Map.get(params, @param_prefix <> Atom.to_string(option))
        parse_control(option, kind, raw)
      end)
    end

    @doc """
    Returns the controls, as iodata, set to `options`.
    """
    def fields(options) do
      [
        "<fieldset class=\"mi-field-wide mi-fieldset\">",
        "<legend>",
        ~t"Formatter options",
        "</legend>",
        "<p class=\"mi-hint\">",
        ~t"Each control sets one entry of the component's <code>:formatter_options</code> attribute. Leave a control blank for the hook's default.",
        "</p>",
        "<div class=\"mi-fieldset-grid\">",
        Enum.map(@controls, fn {option, kind} -> control(option, kind, options) end),
        "</div>",
        "</fieldset>"
      ]
    end

    @doc """
    Returns the `formatter_options={...}` HEEx attribute for
    `options`, or `nil` when there are none.
    """
    def heex_attr([]) do
      nil
    end

    def heex_attr(options) do
      entries =
        Enum.map_join(options, ", ", fn {option, value} -> "#{option}: #{literal(value)}" end)

      "  formatter_options={[#{entries}]}"
    end

    # A step is written as the number a caller would type.
    defp literal(%Decimal{} = value) do
      Decimal.to_string(value, :normal)
    end

    defp literal(value) do
      inspect(value)
    end

    defp parse_control(_option, _kind, raw) when raw in [nil, ""] do
      []
    end

    defp parse_control(option, :boolean, "true") do
      [{option, true}]
    end

    defp parse_control(option, :boolean, "false") do
      [{option, false}]
    end

    defp parse_control(option, {:enum, values}, raw) do
      case Enum.find(values, &(Atom.to_string(&1) == raw)) do
        nil -> []
        value -> [{option, value}]
      end
    end

    defp parse_control(option, :padding, raw) do
      case raw do
        "true" -> [{option, true}]
        "false" -> [{option, false}]
        "floats" -> [{option, :floats}]
        other -> [{option, integer_or_text(other)}]
      end
    end

    defp parse_control(option, :character, "none") do
      [{option, nil}]
    end

    defp parse_control(option, :character, raw) do
      [{option, raw}]
    end

    defp parse_control(option, :step, "progressive") do
      [{option, :progressive}]
    end

    defp parse_control(option, :step, raw) do
      case Decimal.parse(raw) do
        {decimal, ""} -> [{option, decimal}]
        _other -> [{option, raw}]
      end
    end

    defp parse_control(_option, _kind, _raw) do
      []
    end

    defp integer_or_text(raw) do
      case Integer.parse(raw) do
        {integer, ""} -> integer
        _other -> raw
      end
    end

    defp control(option, kind, options) do
      name = @param_prefix <> Atom.to_string(option)
      current = current_text(options, option)
      Render.field(Atom.to_string(option), input(name, kind, current), hint: hint(kind))
    end

    defp current_text(options, option) do
      case Keyword.fetch(options, option) do
        {:ok, nil} -> "none"
        {:ok, %Decimal{} = value} -> Decimal.to_string(value, :normal)
        {:ok, value} -> to_string(value)
        :error -> ""
      end
    end

    defp input(name, :boolean, current) do
      select(name, ["true", "false"], current)
    end

    defp input(name, {:enum, values}, current) do
      select(name, Enum.map(values, &Atom.to_string/1), current)
    end

    defp input(name, :padding, current) do
      select(name, @padding_choices, current)
    end

    defp input(name, kind, current) when kind in [:character, :step] do
      [
        ~s(<input type="text" data-mi-reactive name="),
        Render.escape(name),
        ~s(" value="),
        Render.escape(current),
        ~s(">)
      ]
    end

    defp select(name, choices, current) do
      [
        ~s(<select data-mi-reactive name="),
        Render.escape(name),
        ~s(">),
        option_tag("", ~t"— default —", current),
        Enum.map(choices, &option_tag(&1, &1, current)),
        "</select>"
      ]
    end

    defp option_tag(value, label, current) do
      selected =
        if value == current do
          " selected"
        else
          ""
        end

      [
        ~s(<option value="),
        Render.escape(value),
        ~s("),
        selected,
        ">",
        Render.escape(label),
        "</option>"
      ]
    end

    defp hint(:character) do
      ~t"One punctuation mark or symbol; none turns it off."
    end

    defp hint(:step) do
      ~t"A positive number, or progressive."
    end

    defp hint(_kind) do
      nil
    end
  end
end
