defmodule MergeFiles do
  def run([output | inputs]) when inputs != [] do
    if Enum.any?(inputs, &(path_key(&1) == path_key(output))) do
      raise ArgumentError, "Output must be different from input files."
    end

    # Один набор уже найденных строк используется для всех входных файлов.
    {seen, reversed, total} =
      Enum.reduce(inputs, {MapSet.new(), [], 0}, &read_file/2)

    lines = Enum.reverse(reversed)
    File.write!(output, Enum.map(lines, &[&1, "\n"]))
    unique = MapSet.size(seen)

    IO.puts("Total lines: #{total}")
    IO.puts("Unique lines: #{unique}")
    IO.puts("Duplicates removed: #{total - unique}")
    IO.puts("Saved: #{output}")
  end

  def run(_) do
    IO.puts(:stderr, "Usage: elixir main.exs <output.txt> <input1.txt> [input2.txt ...]")
    System.halt(1)
  end

  defp path_key(path), do: path |> Path.expand() |> String.downcase()

  defp read_file(path, state) do
    path
    |> File.stream!(:line, [:trim_bom])
    |> Enum.reduce(state, fn raw, {seen, lines, total} ->
      unless String.valid?(raw) do
        raise ArgumentError, "Input must be valid UTF-8: #{path}"
      end

      # Удаляем только окончание строки, сохраняя пробелы и регистр.
      line = String.replace_suffix(raw, "\n", "")

      if MapSet.member?(seen, line) do
        {seen, lines, total + 1}
      else
        {MapSet.put(seen, line), [line | lines], total + 1}
      end
    end)
  end
end

try do
  MergeFiles.run(System.argv())
rescue
  error in [File.Error, ArgumentError] ->
    IO.puts(:stderr, "Error: #{Exception.message(error)}")
    System.halt(1)
end
